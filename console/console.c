#include <stdio.h>
#include <string.h>

extern void *consinit(int cib_limit);
extern void  conswait(void *comm_ptr);
extern int   conspoll(void *comm_ptr, char *buf, int max_len);
extern void  conswto(const char *msg);
extern void  consslp(int centiseconds);

/* Placeholder for non-blocking I/O or periodic background work.
 * Return 1 if work was performed (skip sleep), or 0 if idle. */
static int do_nonblocking_work(unsigned long *ticks) {
    (*ticks)++;
    return 0;
}

int main(void) {
    void *comm;
    char cmd[128];
    char reply[124];
    int running = 1;
    unsigned long ticks = 0;

    /* Allow up to 4 queued MODIFY commands */
    comm = consinit(4);
    if (!comm) {
        conswto("CONS001E FAILED TO INITIALIZE CONSOLE INTERFACE");
        return 8;
    }

    conswto("CONS000I SERVER READY. USE F <JOB>,CMD OR P <JOB>");

    while (running) {
        int rc;

        /* 1. Drain any pending operator commands without blocking */
        while ((rc = conspoll(comm, cmd, sizeof(cmd))) != 0) {
            if (rc == 1) {
                snprintf(reply, sizeof(reply), "CONS002I RECEIVED: %s", cmd);
                conswto(reply);

                if (strcmp(cmd, "STATUS") == 0) {
                    snprintf(reply, sizeof(reply),
                             "CONS003I STATUS: ACTIVE (TICKS=%lu)", ticks);
                    conswto(reply);
                } else if (strcmp(cmd, "RESET") == 0) {
                    ticks = 0;
                    conswto("CONS004I TICK COUNTER RESET");
                } else if (strcmp(cmd, "QUIT") == 0) {
                    conswto("CONS005I SHUTTING DOWN ON MODIFY QUIT");
                    running = 0;
                } else {
                    conswto("CONS006W UNKNOWN COMMAND (TRY STATUS, RESET, QUIT)");
                }
            } else if (rc == 2) {
                conswto("CONS007I SHUTTING DOWN ON STOP COMMAND");
                running = 0;
            }
        }

        if (!running) {
            break;
        }

        /* 2. Perform non-blocking work; sleep 250ms if idle */
        if (!do_nonblocking_work(&ticks)) {
            consslp(25);
        }
    }

    conswto("CONS008I SERVER TERMINATED CLEANLY");
    return 0;
}
