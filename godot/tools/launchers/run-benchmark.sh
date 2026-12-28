#!/bin/sh
cd "$(dirname "$0")" && exec ./LastShiftBelow.x86_64 -- --benchmark --frames=600 --warmup=120 "--out=$PWD/benchmark.json"
