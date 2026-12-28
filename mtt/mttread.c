/* mttread.c - print the MVS 3.8 master trace table, newest first */
#include <stdio.h>
#define asm __asm__     /* libc370 headers use asm, not in C89 */
#include <mvs/mtt.h>        /* libc370 2.x; in 1.x: <clibmtt.h> */

int main(void)
{
    CMTT *cmtt;
    MTENTRY **list;
    MTENTRY *e;
    unsigned n;

    cmtt = cmtt_new();              /* private copy of the table */
    if (cmtt == NULL) {
        fprintf(stderr, "cmtt_new failed\n");
        return 8;
    }

    list = cmtt_get_array(cmtt);    /* oldest entry first */
    n = list ? array_count(&list) : 0;

    while (n > 0) {
        e = list[--n];
        printf("%.*s\n", (int)e->mtentlen, (const char *)e->mtentdat);
    }

    cmtt_free(&cmtt);               /* frees the array as well */
    return 0;
}
