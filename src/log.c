/* log.c - the log. A line goes into memory and a thread takes it to the disk five times a second, so writing one costs no
 * time where it is written. Every run has a file of its own.
 * The same lines go to \HDD3\homebrew\logs\AAProdigy\view.log, the folder all apps share (applog.h). Any app can read that one and
 * it may be sent away, so nothing private belongs into a line: no name, title, street, number, address. */
#include "unit.h"
#include "../ihu/applog.h"
#include "../ihu/thread.h"

#define ROOM (512 * 1024u)
#define FILE_MOST (6u * 1024 * 1024)                   /* then only what matters, and nothing after twice that */
#define RUNS 12
#define SAMPLE_MOST (1024u * 1024)
const wchar_t *g_data;
const wchar_t *g_app;
volatile unsigned log_count;
static lock lk;
static char *mem;
static volatile u32 put_at, on_disk;
static u32 got_at, lost, written;
static wchar_t dir[300], file[340], sample_file[340], pattern[340];
static int stem;                                       /* letters before the number in the names of our files */
static HANDLE out = INVALID_HANDLE_VALUE;
static int started;
static HANDLE wake;
#define TAIL 48
static char tail[TAIL][200];

void log_line(int level, const char *f, ...)
{
  char t[1100];
  u32 now = GetTickCount();
  va_list ap;
  if (!started) return;
  int n = fmt(t, sizeof t, "%5d.%03d %s ", now / 1000, now % 1000, level == AA_ERROR ? "ERROR" : level == AA_INFO ? "     " : "    .");
  const int head = n;
  va_start(ap, f);
  n += fmt_v(t + n, (int)sizeof t - n - 2, f, ap);
  va_end(ap);
  t[n] = 0;
  lock_in(&lk);
  if (level != AA_DETAIL) {
    char *to = tail[log_count % TAIL];
    int i = 0;
    for (; t[head + i] && i < 199; i++) to[i] = t[head + i];
    to[i] = 0;
    log_count++;
  }
  if ((level != AA_DETAIL || written < FILE_MOST) && written < 2 * FILE_MOST) {
    t[n++] = '\r'; t[n++] = '\n';
    if (ROOM - (put_at - got_at) < (u32)n) lost++;
    else for (int i = 0; i < n; i++) mem[(put_at + (u32)i) % ROOM] = t[i];
    if (ROOM - (put_at - got_at) >= (u32)n) put_at += (u32)n;
  }
  lock_out(&lk);
}

int log_tail(char *to, int cap, int lines)
{
  int o = 0;
  lock_in(&lk);
  u32 end = log_count, from = end > (u32)lines ? end - (u32)lines : 0;
  if (end - from > TAIL) from = end - TAIL;
  for (; from < end; from++) o += fmt(to + o, cap - o, "%s%s", o ? "\n" : "", tail[from % TAIL]);
  lock_out(&lk);
  return o;
}

void log_flush(void)
{
  if (!started || !wake) return;
  u32 to = put_at, t = GetTickCount();
  SetEvent(wake);
  while ((int)(on_disk - to) < 0 && GetTickCount() - t < 500) Sleep(5);
}

static void to_disk(void)
{
  static char piece[16384];
  int wrote_any = 0, has_upto = 0;
  u32 last_upto = 0, drained = 0;
  for (;;) {
    u32 n = 0, l, upto;
    lock_in(&lk);
    if (drained < ROOM) {
      n = put_at - got_at;
      if (n > sizeof piece) n = sizeof piece;
      for (u32 i = 0; i < n; i++) piece[i] = mem[(got_at + i) % ROOM];
      while (n && piece[n - 1] != '\n') n--;              /* whole lines: the shared log may go on in a new file after any piece */
      got_at += n;
    }
    upto = got_at;
    l = lost; lost = 0;
    lock_out(&lk);
    DWORD put;
    if (l) {
      char t[80];
      int k = fmt(t, sizeof t, "ERROR [log] %u lines lost here: too many at once\r\n", l);
      if (out != INVALID_HANDLE_VALUE) { WriteFile(out, t, (DWORD)k, &put, 0); wrote_any = 1; }
      applog_write(t, (unsigned)k);
    }
    if (!n) {
      if (wrote_any && out != INVALID_HANDLE_VALUE) FlushFileBuffers(out);
      if (has_upto) { __sync_synchronize(); on_disk = last_upto; }
      return;
    }
    applog_write(piece, n);
    if (out != INVALID_HANDLE_VALUE) { WriteFile(out, piece, n, &put, 0); wrote_any = 1; }
    written += n; drained += n;
    last_upto = upto; has_upto = 1;
  }
}

/* what the user may put on the stick for us, in the folder AAProdigy: settings.txt, and the certificate with its key */
static int fetch(const wchar_t *stick, const wchar_t *name, const wchar_t *as)
{
  wchar_t w[320];
  DWORD n = 0, put = 0;
  wsprintfW(w, L"\\%s\\%s\\%s", stick, APP_FOLDER, name);
  if (!ihu_file_exists(w)) return 0;
  char *b = ihu_read_file(w, &n);
  if (!b || !n || n > 65536) { LOGE("[stick] %S cannot be used, %u bytes", name, n); if (b) ihu_free(b); return 0; }
  if (as[0] == 's') {                                  /* the settings: only those that are in it change, so it is not copied over ours */
    LOG("[stick] %d settings understood", settings_text(b, n));
    ihu_free(b);
    settings_save();
    return 1;
  }
  wsprintfW(w, L"%s%s", g_data, as);
  HANDLE h = CreateFileW(w, GENERIC_WRITE, 0, 0, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0);
  if (h != INVALID_HANDLE_VALUE) { WriteFile(h, b, n, &put, 0); FlushFileBuffers(h); CloseHandle(h); }
  LOG("[stick] %S taken over, %u of %u bytes", name, put, n);
  ihu_free(b);
  return put == n;
}

static void take_from(const wchar_t *stick)
{
  static const wchar_t *const pairs[][2] = { { L"headunit.crt", L"headunit.key" }, { L"identity-cert.pem", L"identity-key.pem" } };
  fetch(stick, L"settings.txt", L"settings.txt");
  for (int i = 0; i < 2; i++) {
    int a = fetch(stick, pairs[i][0], L"user-cert.pem"), b = fetch(stick, pairs[i][1], L"user-key.pem");
    if (a && b) { session_identity(); return; }
    if (a || b) LOGE("[stick] both files are needed: %S and %S", pairs[i][0], pairs[i][1]);
  }
}

/* our view.log onto the root of a stick, so that it can be read on a PC: when a stick is found and once a minute after */
static void give_log_to(const wchar_t *stick)
{
  wchar_t w[340], r[340];
  DWORD n = 0, put = 0;
  applog_path(r, 0);
  wsprintfW(w, L"\\%s\\AAProdigy-view.log", stick);
  char *b = ihu_read_file(r, &n);
  if (!b || !n || n > 4u * 1024u * 1024u) { if (b) ihu_free(b); return; }
  HANDLE h = CreateFileW(w, GENERIC_WRITE, 0, 0, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0);
  if (h != INVALID_HANDLE_VALUE) { WriteFile(h, b, n, &put, 0); FlushFileBuffers(h); CloseHandle(h); }
  else LOGE("[stick] AAProdigy-view.log cannot be written, error %u", GetLastError());
  ihu_free(b);
}

static void sticks(void)                               /* reads settings and certificates off a stick; gives our log back to it */
{
  static int before;
  static u32 gave;
  wchar_t w[340];
  WIN32_FIND_DATAW s;
  int any = 0;
  HANDLE h = FindFirstFileW(L"\\UH*", &s);
  if (h != INVALID_HANDLE_VALUE) {
    do {
      wsprintfW(w, L"\\%s\\%s", s.cFileName, APP_FOLDER);
      if (!(s.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) || !ihu_file_exists(w)) continue;
      any = 1;
      if (!before) { LOG("[stick] found: %S", s.cFileName); take_from(s.cFileName); }
      if (GetTickCount() - gave >= 60000) { gave = GetTickCount(); give_log_to(s.cFileName); }
    } while (FindNextFileW(h, &s));
    FindClose(h);
  }
  before = any;
}

/* the first pictures as they came, for looking at them on a PC */
static HANDLE sample = INVALID_HANDLE_VALUE;
static u32 sampled;
void log_sample(const u8 *p, u32 n)
{
  DWORD put;
  if (!started || !g_set.sample || sampled > SAMPLE_MOST) return;
  if (sample == INVALID_HANDLE_VALUE) sample = CreateFileW(sample_file, GENERIC_WRITE, FILE_SHARE_READ, 0, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0);
  if (sample == INVALID_HANDLE_VALUE) { sampled = 0xFFFFFFFF; return; }
  WriteFile(sample, p, n, &put, 0);
  sampled += n;
  if (sampled > SAMPLE_MOST) { CloseHandle(sample); LOG("[frame] the first %u bytes of the pictures are kept in %S", sampled, sample_file); }
}

typedef struct { void *base, *first; u32 first_protect, size, state, protect, type; } vmem_info;
static DWORD (*vquery)(const void *, vmem_info *, DWORD);

static int fatal_exception(const DWORD *r)
{
  if (r[1] & 0x66u) return 0;                          /* EXCEPTION_UNWINDING | EXIT_UNWIND | TARGET_UNWIND | COLLIDED_UNWIND */
  if (r[0] == 0x80000002u) return 1;                   /* EXCEPTION_DATATYPE_MISALIGNMENT */
  if (r[0] == 0xC0000027u || r[0] == 0xC0000029u) return 0;      /* STATUS_UNWIND / STATUS_UNWIND_CONSOLIDATE */
  return (r[0] & 0xF0000000u) == 0xC0000000u;
}

static int readable_words(u32 sp)
{
  vmem_info m;
  memset(&m, 0, sizeof m);
  if (!sp || (sp & 3) || !vquery) return 0;
  if (vquery((const void *)(size_t)sp, &m, sizeof m) < sizeof m) return 0;
  if (m.state != 0x1000u || (m.protect & 0x101u) || !(m.protect & 0xEEu)) return 0;
  u32 base = (u32)(size_t)m.base;
  if (sp < base || sp - base >= m.size) return 0;
  u32 avail = (m.size - (sp - base)) / 4;
  return avail > 24 ? 24 : (int)avail;
}

/* a crash: written straight to the file, as there may be no later. The addresses are counted from ihu_main, whose place is in the log. */
static LONG on_crash(void **info)
{
  static volatile int in_crash, count;
  static char t[900];
  DWORD put;
  if (!info || !info[0] || !info[1]) return 0;
  const DWORD *r = info[0], *c = info[1];              /* EXCEPTION_RECORD; CONTEXT: flags, r0 to r12, sp, lr, pc, psr */
  if (!fatal_exception(r)) return 0;
  if (__sync_lock_test_and_set(&in_crash, 1)) return 0;
  plane_crash();                                       /* the driver display first: it may be reading memory of ours */
  if (__sync_fetch_and_add(&count, 1) <= 5 && out != INVALID_HANDLE_VALUE) {
    u32 sp = c[14];
    int words = readable_words(sp);
    int n = fmt(t, sizeof t, "\r\nERROR [crash] code %x at %x, address %x %x\r\n", r[0], r[3], r[4] ? r[5] : 0, r[4] > 1 ? r[6] : 0);
    for (int i = 1; i <= 17; i++) n += fmt(t + n, (int)sizeof t - n, "%s=%x ", i == 14 ? "sp" : i == 15 ? "lr" : i == 16 ? "pc" : i == 17 ? "psr" : i > 10 ? "r1+" : "r", c[i]);
    n += fmt(t + n, (int)sizeof t - n, "\r\nthis program's ihu_main is at %x; stack:", (u32)ihu_main);
    for (int i = 0; i < words && ((sp + 4u * (u32)i) & 0xFFF || !i); i++) n += fmt(t + n, (int)sizeof t - n, " %x", ((const DWORD *)sp)[i]);
    n += fmt(t + n, (int)sizeof t - n, "\r\n");
    WriteFile(out, t, (DWORD)n, &put, 0);
    FlushFileBuffers(out);
    applog_write(t, (unsigned)n);
  }
  __sync_lock_release(&in_crash);
  return 0;                                            /* EXCEPTION_CONTINUE_SEARCH */
}

static DWORD log_thread(void *unused)
{
  (void)unused;
  touch_stack(6);
  for (u32 looked = GetTickCount() - 3000; ; ) {
    to_disk();
    if (GetTickCount() - looked >= 5000) { looked = GetTickCount(); sticks(); }
    WaitForSingleObject(wake, 200);
  }
  return 0;
}

static int number_of(const wchar_t *name)              /* "service-0012.log" -> 12 */
{
  int n = 0;
  for (int i = stem; i < stem + 4; i++) { if (name[i] < '0' || name[i] > '9') return -1; n = n * 10 + name[i] - '0'; }
  return n;
}

void log_start(const wchar_t *program)
{
  WIN32_FIND_DATAW r;
  int last = 0;
  stem = (int)ihu_wcslen(program) + 1;
  lock_init(&lk);
  mem = ihu_alloc(ROOM);
  wsprintfW(dir, L"%slogs", g_data);
  CreateDirectoryW(dir, 0);
  wsprintfW(pattern, L"%s\\%s-*", dir, program);
  for (int pass = 0; pass < 2; pass++) {
    HANDLE h = FindFirstFileW(pattern, &r);
    if (h == INVALID_HANDLE_VALUE) break;
    do {
      int n = number_of(r.cFileName);
      if (n > last) last = n;
      if (pass && n >= 0 && n <= last - RUNS) { wsprintfW(file, L"%s\\%s", dir, r.cFileName); DeleteFileW(file); }
    } while (FindNextFileW(h, &r));
    FindClose(h);
  }
  last = last % 9999 + 1;
  wsprintfW(file, L"%s\\%s-%04d.log", dir, program, last);
  wsprintfW(sample_file, L"%s\\%s-%04d.h264", dir, program, last);
  out = CreateFileW(file, GENERIC_WRITE, FILE_SHARE_READ, 0, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0);
  started = mem != 0;
  applog_start(L"\\HDD3", APP_FOLDER, program);
  ihu_log_also = applog_write;
  HANDLE core = LoadLibraryW(L"coredll.dll");
  void *(*fast)(void *, const void *, size_t) = core ? GetProcAddressW(core, L"memcpy") : 0;
  void *(*handler)(DWORD, void *) = core ? GetProcAddressW(core, L"AddVectoredExceptionHandler") : 0;
  vquery = core ? GetProcAddressW(core, L"VirtualQuery") : 0;
  if (fast) copy_fast = fast;
  if (handler) handler(0, on_crash);
  WORD t[8] = { 0 };
  GetLocalTime(t);
  LOG("[log] run %d, %04d-%02d-%02d %02d:%02d:%02d by the unit's clock; the numbers in front are seconds since the unit started", last, t[0], t[1], t[3], t[4], t[5], t[6]);
}
void log_run(void) { wake = CreateEventW(0, 0, 0, 0); thread_start("log", log_thread, 0, 0, 251); }

/* ---- small things that need the log ---- */
void *(*copy_fast)(void *, const void *, size_t) = memcpy;

HANDLE thread_start(const char *name, DWORD (*fn)(void *), void *arg, DWORD stack, int priority)
{
  DWORD id = 0;
  HANDLE th = ihu_thread(stack, fn, arg, stack ? 0x10000 /* STACK_SIZE_PARAM_IS_A_RESERVATION */ : 0, &id);
  if (!th) { LOGE("[thread] %s cannot be started, error %u", name, GetLastError()); return 0; }
  static int (*set)(HANDLE, int);
  if (!set) { HANDLE core = LoadLibraryW(L"coredll.dll"); if (core) set = GetProcAddressW(core, L"CeSetThreadPriority"); }
  int ok = priority != 251 && set ? set(th, priority) : 1;
  LOGD("[thread] %s: %x, priority %d%s", name, id, priority, ok ? "" : " refused");
  return th;
}

HANDLE dll_load(const char *name)
{
  wchar_t w[80];
  int i = 0;
  for (; name[i] && i < 79; i++) w[i] = (wchar_t)name[i];
  w[i] = 0;
  HANDLE h = LoadLibraryW(w);
  if (h) LOGD("[dll] %s loaded", name); else LOGE("[dll] %s cannot be loaded, error %u", name, GetLastError());
  return h;
}

void *dll_function(HANDLE dll, const char *name)
{
  wchar_t w[220];
  int i = 0;
  if (!dll) return 0;
  for (; name[i] && i < 219; i++) w[i] = (wchar_t)name[i];
  w[i] = 0;
  void *p = GetProcAddressW(dll, w);
  if (!p) LOGE("[dll] there is no %s", name);
  return p;
}
