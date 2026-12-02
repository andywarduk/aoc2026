#!/bin/bash

for day in $(seq 1 25)
do
    [ -f "day$(printf %02d $day)/main.zig" ] && ./RunRel.sh $day
done
