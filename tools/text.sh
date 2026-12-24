#!/bin/bash
cd "$(dirname "$0")/.."; for b in "$@"; do node -e "console.log('#$b');for(const x of require('./data/$b.js'))console.log(x[0]+' '+x[1]+' '+x[2]+'|'+x[3]+'|'+x[4])"; done
