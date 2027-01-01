/* words_host.c - src/words.c and src/strip.c on the PC, against a real Qt 5.1 (32 bits, made with MSVC). Run by tests/words.py.
 *
 *   words_host <folder with Qt5Gui.dll> <result file> <font file or -> <what: beat, late, hurry, lacks> @<file with sign, distance, road, song, ... with a 0 between; a song that begins with "lanes " is lanes>
 *
 * The names on the unit are the ones MSVC gives for ARM; here they are changed to those for x86. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define QT __attribute__((thiscall))
#include "../src/words.c"
#include "../src/strip.h"
__declspec(dllimport) void *__stdcall LoadLibraryA(const char *);
__declspec(dllimport) void *__stdcall GetProcAddress(void *, const char *);
__declspec(dllimport) int __stdcall SetDllDirectoryA(const char *);

static const char *lacks = "";
const wchar_t *g_app = L"app\\";                        /* and none of the Japanese letters there: what is missing is for the unit's Qt */
int t_name(wchar_t *to, const wchar_t *f, ...) { (void)f; to[0] = 0; return 0; }
void *t_read(const wchar_t *name, DWORD *size) { (void)name; *size = 0; return 0; }
void t_free(void *p) { free(p); }
void log_line(int level, const char *f, ...) { char t[400]; va_list ap; (void)level; va_start(ap, f); fmt_v(t, sizeof t, f, ap); va_end(ap); printf("log %s\n", t); }
HANDLE dll_load(const char *name) { return LoadLibraryA(name); }
void *dll_function(HANDLE dll, const char *name)
{
  char n[200]; snprintf(n, sizeof n, "%s", name);
  if (*lacks && strstr(n, lacks)) return 0;
  static const char *const kinds[] = { "@@QAA", "@@QBA", "@@UAA" };
  for (int i = 0; i < 3; i++) { char *p = strstr(n, kinds[i]); if (p) { p[4] = 'E'; break; } }
  void *f = GetProcAddress(dll, n);
  if (!f) printf("log no %s\n", n);
  return f;
}
static char **line; static int sheet;
static void put(FILE *f) { static u32 row[640]; for (int y = 0; y < 480; y++) { memset(row, 0, sizeof row); strip_row(y, row, 0, 640); fwrite(row, 4, 640, f); } sheet++; }
static int says(char **l) { int lanes = !strncmp(l[3], "lanes ", 6); return strip_set(atoi(l[0]), 0, 0, l[1], l[2], lanes ? l[3] + 6 : "", 20) | strip_song(lanes ? "" : l[3], "", 0, 0); }
int main(int n, char **a)
{
  static int one = 1; static char *self[] = { "words", 0 }; static u32 app[64], text[4]; int beat = !strcmp(a[4], "beat");
  if (n < 6) return 2;
  setvbuf(stdout, 0, _IONBF, 0);
  SetDllDirectoryA(a[1]);
  HANDLE g = LoadLibraryA("Qt5Gui.dll");
  if (!g) { printf("no Qt\n"); return 3; }
  ((QT void *(*)(void *, int *, char **, int))GetProcAddress(g, "??0QGuiApplication@@QAE@AAHPAPADH@Z"))(app, &one, self, 0x50100);
  if (strcmp(a[3], "-")) {
    void *(*from)(void *, const char *, int) = (void *(*)(void *, const char *, int))GetProcAddress(LoadLibraryA("Qt5Core.dll"), "?fromUtf8@QString@@SA?AV1@PBDH@Z");
    printf("font %d\n", ((int (*)(void *))GetProcAddress(g, "?addApplicationFont@QFontDatabase@@SAHABVQString@@@Z"))(from(text, a[3], -1)));
  }
  if (!strncmp(a[4], "lacks=", 6)) { lacks = a[4] + 6; beat = 1; }
  static char all[65536], *part[400]; int parts = 0;
  FILE *f = fopen(a[5] + 1, "rb"); size_t got = f ? fread(all, 1, sizeof all - 1, f) : 0;
  if (f) fclose(f);
  for (size_t i = 0; i <= got && parts < 400; i += strlen(all + i) + 1) part[parts++] = all + i;
  f = fopen(a[2], "wb");
  for (line = part; line + 3 < part + parts; line += 4) {
    printf("strip %d\n", says(line)); put(f);      /* before the page's thread has been there */
    if (!strcmp(a[4], "hurry") && line + 7 >= part + parts) for (int i = 0; i < 12; i++) { words_beat(); says(line); }      /* the page's thread was busy until the last */
    if (beat) for (int i = 0; i < 8; i++) words_beat();
    printf("strip %d\n", says(line)); put(f);
  }
  fclose(f); printf("sheets %d\n", sheet); fflush(stdout);
  _Exit(0);
}
