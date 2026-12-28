#include <stdio.h>
#include "shape.h"

void oldmain(void) {
    Shape *shapes[3];
    int i;

    shapes[0] = (Shape *)rct_new(10, 20, 5, 4);
    shapes[1] = (Shape *)cir_new(0, 0, 10);
    shapes[2] = (Shape *)fcir_new(5, 5, 10, 42);

    for (i = 0; i < 3; i++) {
        Shape *s = shapes[i];
        Circle *c;
        FilledCircle *fc;

        if (!s) continue;

        printf("Type: %-12s | Area: %d", shp_type(s), shp_area(s));

        /* Matches BOTH Circle and FilledCircle */
        if ((c = cir_cast(s)) != NULL) {
            printf(" | Radius: %d", c->radius);

            /* Matches ONLY FilledCircle */
            if ((fc = fcir_cst(s)) != NULL) {
                printf(" | Color: %d", fc->color);
            }
        }
        printf("\n");

        shp_free(s);
    }
}

int main(void) {
    oldmain();
    Shape *fc = (Shape *)fcir_new(5, 5, 10, 42);
    if (fc) {
        shp_draw(fc); /* Prints: Shape at (5,5) [Circle r=10] [Fill color=42] */
        printf("\n");
        shp_free(fc);
    }
    return 0;
}
