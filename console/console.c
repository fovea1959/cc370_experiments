#include <stdio.h>
#include <string.h>

extern void *consinit(int cib_limit);
extern void  conswait(void *comm_ptr);
extern int   conspoll(void *comm_ptr, char *buf, int max_len);
extern void  conswto(const char *msg);

int main(void) {
    void *comm;
    char cmd[128];
    char reply[124];
    int running = 1;

    comm = consinit(4);
    if (!comm) {
        conswto("CONS001E FAILED TO INITIALIZE CONSOLE INTERFACE");
        return 8;
    }

    conswto("CONS000I SERVER READY. USE F <JOB>,CMD OR P <JOB>");

    while (running) {
        conswait(comm);

        int rc;
        while ((rc = conspoll(comm, cmd, sizeof(cmd))) != 0) {
            if (rc == 1) {
                snprintf(reply, sizeof(reply), "CONS002I RECEIVED: %s", cmd);
                conswto(reply);

                if (strcmp(cmd, "STATUS") == 0) {
                    conswto("CONS003I STATUS: ACTIVE AND HEALTHY");
                } else if (strcmp(cmd, "QUIT") == 0) {
                    conswto("CONS004I SHUTTING DOWN ON MODIFY QUIT");
                    running = 0;
                }
            } else if (rc == 2) {
                conswto("CONS005I SHUTTING DOWN ON STOP COMMAND");
                running = 0;
            }
        }
    }

    return 0;
}
