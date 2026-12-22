# APB Timer - simulation makefile
#
#   make            -> compile + run TEST (default timer_test) on Questa
#   make TEST=error_test
#   make regress    -> run every UVM test
#   make simple     -> directed tb_simple on Icarus Verilog (free)

TEST  ?= timer_test
TESTS  = register_test timer_test reset_test error_test irq_test random_test

INCS = +incdir+../sequence_item +incdir+../agents +incdir+../sequences \
       +incdir+../scoreboard +incdir+../coverage +incdir+../env +incdir+../tests

# Compile order: RTL -> interface -> package (all classes) -> top
SRCS = ../rtl/apb_slave.sv ../tb/apb_if.sv ../tb/apb_pkg.sv ../tb/tb_top.sv

all: clean compile sim

clean:
	rm -rf work transcript *.wlf *.log *.vcd sim_simple

compile:
	vlib work
	vlog -sv -L mtiUvm $(INCS) $(SRCS)
	vopt +acc tb_top -o top_opt

sim:
	vsim -c top_opt -do "run -all; quit" +UVM_TESTNAME=$(TEST) -l $(TEST).log

sim_gui:
	vsim top_opt -do "add wave -r /*; run -all" +UVM_TESTNAME=$(TEST)

regress: clean compile
	@for t in $(TESTS); do $(MAKE) --no-print-directory sim TEST=$$t; done
	@grep -H "TEST PASSED\|TEST FAILED" *.log

simple:
	iverilog -g2012 -o sim_simple ../rtl/apb_slave.sv ../tb/tb_simple.sv
	vvp sim_simple

.PHONY: all clean compile sim sim_gui regress simple
