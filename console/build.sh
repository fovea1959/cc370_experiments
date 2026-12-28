#/bin/bash

P=cnsltest
cc370 *.c *.s -flinker-output=xmit \
	-Wl,--blocksize,6144 \
	-Wl,-o,${P}_mvs \
	-Wl,--name,${P} \


rc=$?

if (( rc != 0 )); then
    echo "Failed with exit code $rc"
    exit "$rc"
fi

upload-ld370.py --dsn wegscd.linklib --xmit ${P}_mvs.xmit --out ${P}_mvs.jcl
ncat --send-only -w1 localhost 33506 < ${P}_mvs.jcl
