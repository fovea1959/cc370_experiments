#/bin/bash

P=cnsltest
cc370 *.c *.s -flinker-output=xmit \
	-Wl,--blocksize,6144 \
	-Wl,-o,${P}.loadlib.nosave \
	-Wl,--name,${P} \


rc=$?

if (( rc != 0 )); then
    echo "Failed with exit code $rc"
    exit "$rc"
fi

upload-ld370.py --dsn wegscd.linklib --xmit ${P}.loadlib.nosave.xmit --out ${P}_jcl.nosave
ncat --send-only -w1 localhost 33506 < ${P}_jcl.nosave
