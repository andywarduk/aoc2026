#!/bin/bash

if [ "x$1" == "x" ]; then
	echo "Must give a day number"
	exit 1
fi

if [ "$1" -lt 1 -o "$1" -gt 25 ]; then
	echo "Day number invalid"
	exit 1
fi

daypad="$(printf %02d $1)"

if [ ! -f "day$daypad/main.zig" ]; then
	echo "day$daypad/main.zig does not exist - create it with ./NewDay.sh $1"
	exit 1
fi

zig build test-day$daypad --summary all
