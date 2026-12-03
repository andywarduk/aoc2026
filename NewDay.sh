#!/bin/bash

if [ "x$1" == "x" ]; then
	echo "Must give a day number"
	exit 1
fi

if [ "$1" -lt 1 -o "$1" -gt 25 ]; then
	echo "Day number invalid"
	exit 1
fi

day="$1"
daypad="$(printf %02d $day)"
dir=day$daypad

if [ -d "$dir" ]; then
    echo "$dir already exists"
    exit 2
fi

mkdir "$dir"
sed "s|^const day = 0;.*|const day = $day;|" template/main.zig > "$dir/main.zig"
cp template/tests.zig "$dir/tests.zig"

echo "Created $dir/main.zig and $dir/tests.zig - run with ./Run.sh $day, test with ./Test.sh $day"
