iverilog -g2012 -o sim.out `
src/core/*.v `
src/*.v `
tb/interfaces/*.sv `
tb/monitors/*.sv `
tb/scoreboards/*.sv `
tb/tests/*.sv `
tb/top_soc_tb.sv

vvp sim.out
gtkwave top_soc.vcd
