/* mttread.c - follow the MVS 3.8 master trace table */
#define asm __asm__     /* libc370 headers use asm, not in C89 */
#include <stdio.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include <mvs/mtt.h>        /* libc370 2.x; in 1.x: <clibmtt.h> */

#define INTERVAL    2       /* seconds between looks            */
#define SAVEMAX     512     /* bytes of an entry to remember    */

/* the newest entry already seen: where it was and what it held */
static unsigned seen_off;
static unsigned seen_len;           /* 0 = nothing seen yet     */
static char     seen[SAVEMAX];

static unsigned entry_size(const MTENTRY *e)
{
    unsigned len;

    len = 10 + (unsigned)e->mtentlen;
    return len > SAVEMAX ? SAVEMAX : len;
}

/* index of the first entry newer than the one seen, -1 if gone */
static int first_new(const CMTT *cmtt, MTENTRY **list, unsigned n)
{
    const char *e;
    unsigned i;

    for (i = n; i > 0; i--) {
        e = (const char *)list[i - 1];
        if ((unsigned)(e - (const char *)cmtt->mttable) == seen_off &&
            entry_size(list[i - 1]) == seen_len &&
            memcmp(e, seen, seen_len) == 0)
            return (int)i;
    }
    return -1;
}

static void header(void)
{
    time_t now;
    char stamp[32];

    now = time(NULL);
    strftime(stamp, sizeof(stamp), "%Y-%m-%d %H:%M:%S",
             localtime(&now));
    printf("*** %s\n", stamp);
}

static void remember(const CMTT *cmtt, const MTENTRY *e)
{
    seen_off = (unsigned)((const char *)e - (const char *)cmtt->mttable);
    seen_len = entry_size(e);
    memcpy(seen, e, seen_len);
}

int main(void)
{
    CMTT *cmtt;
    MTENTRY **list;
    MTENTRY *e;
    unsigned i, n;
    int first;
    int again = 0;          /* set after the first pass */

    for (;;) {
        cmtt = cmtt_new();          /* fresh copy of the table  */
        if (cmtt == NULL) {
            fprintf(stderr, "cmtt_new failed\n");
            return 8;
        }

        list = cmtt_get_array(cmtt);        /* oldest first     */
        n = list ? array_count(&list) : 0;

        if (n > 0) {
            if (seen_len == 0) {
                first = 0;          /* start: print everything  */
            } else {
                first = first_new(cmtt, list, n);
            }

            /* no header on the first pass or when nothing is new */
            if (again && first != (int)n) {
                header();
            }
            if (first < 0) {
                printf("*** messages may have been missed\n");
                first = 0;
            }

            for (i = (unsigned)first; i < n; i++) {
                e = list[i];
                printf("%.*s\n", (int)e->mtentlen,
                       (const char *)e->mtentdat);
            }
            remember(cmtt, list[n - 1]);
        }
        fflush(stdout);
        again = 1;

        cmtt_free(&cmtt);
        sleep(INTERVAL);
    }
}
