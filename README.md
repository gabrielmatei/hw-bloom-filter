# VHDL Bloom Filter

A simple personal experiment to learn how a Bloom filter translates into hardware using VHDL. Nothing too serious, just exploring and experimenting with hardware design concepts!

## Overview

This project implements a basic Bloom filter in VHDL. It checks 32-bit keys against a 1024-bit array to answer "have I seen this key before?" in just one clock cycle. Adding a new key takes three clock cycles. 

Like all Bloom filters, it can sometimes give a false positive, but it will never give a false negative.

Under the hood, it uses a simple multiplicative hash with three different seeds to compute three positions simultaneously. Checking a key is instant because all three positions are read at the exact same time. Adding a key uses a small state machine to write to those positions one by one. The data is saved in a memory block that avoids using a reset line, which makes it easy to map to efficient Block RAM on an FPGA.

The main focus of this project is running the simulation using GHDL.

## Running the Simulation

You can easily compile and simulate the testbench without having to install GHDL locally by leveraging Docker. Just run the following command from the root of this project:

```bash
docker run --rm -v $(pwd):/project -w /project ghdl/ghdl:ubuntu22-mcode bash -c "\
  ghdl -a --std=08 src/hash_fn.vhd src/bit_array.vhd src/bloom_filter.vhd tb/tb_bloom_filter.vhd && \
  ghdl -e --std=08 tb_bloom_filter && \
  ghdl -r --std=08 tb_bloom_filter"
```
