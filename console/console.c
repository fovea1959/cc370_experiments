#include <stdio.h>
#include <string.h>

extern void *consinit(int cib_limit);
extern void  conswait(void *comm_ptr);
extern int   conspoll(void *comm_ptr, char *buf, int max_len);

int main(void) {
    void *comm;
    char cmd[128];
    int running = 1;

    /* Allow up to 4 queued MODIFY commands */
    comm = consinit(4);
    if (!comm) {
        printf("Failed to initialize MVS console interface.\n");
        return 8;
    }

    printf("Server ready. Use F <jobname>,<cmd> or P <jobname>.\n");
    fflush(stdout);

    while (running) {
        /* Block until F or P command arrives */
        conswait(comm);

        /* Drain all queued CIBs */
        int rc;
        while ((rc = conspoll(comm, cmd, sizeof(cmd))) != 0) {
            if (rc == 1) {
                /* MVS automatically folds unquoted F text to EBCDIC uppercase */
                printf("Received MODIFY command: [%s]\n", cmd);
                if (strcmp(cmd, "STATUS") == 0) {
                    printf("Status: Active and healthy.\n");
                } else if (strcmp(cmd, "QUIT") == 0) {
                    running = 0;
                }
            } else if (rc == 2) {
                printf("Received STOP command. Shutting down.\n");
                running = 0;
            }
            fflush(stdout);
        }
    }

    return 0;
}
