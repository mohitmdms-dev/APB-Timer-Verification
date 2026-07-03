
# File      : Makefile

# Toolchain commands
VLIB = vlib
VMAP = vmap
VLOG = vlog
VOPT = vopt
VSIM = vsim

# Directory paths
RTL_DIR   = ../rtl
TB_DIR    = ../tb
AGENT_DIR = ../agents
ENV_DIR   = ../env
SEQ_DIR   = ../sequences
TEST_DIR  = ../tests
SCORE_DIR = ../scoreboard
COV_DIR   = ../coverage
ITEM_DIR  = ../sequence_item

# Default test to run if none is specified
TEST ?= timer_test

# Compilation flags
# -sv   : Enforce SystemVerilog standard
# -L    : Link the built-in Questa UVM library
VLOG_FLAGS = -sv -L mtiUvm \
             +incdir+$(ITEM_DIR) \
             +incdir+$(AGENT_DIR) \
             +incdir+$(SEQ_DIR) \
             +incdir+$(SCORE_DIR) \
             +incdir+$(COV_DIR) \
             +incdir+$(ENV_DIR) \
             +incdir+$(TEST_DIR)


# Targets

all: clean lib compile optimize sim

clean:
	rm -rf work transcript vsim.wlf *.log *.vcd *.wlf modelsim.ini top_opt

lib:
	# Create and map the working library
	$(VLIB) work
	$(VMAP) work work

compile:
	# 1. Compile RTL
	$(VLOG) $(VLOG_FLAGS) $(RTL_DIR)/apb_slave.sv
	
	# 2. Compile TB Interface and Sequence Item
	$(VLOG) $(VLOG_FLAGS) $(TB_DIR)/apb_if.sv
	$(VLOG) $(VLOG_FLAGS) $(ITEM_DIR)/apb_seq_item.sv
	
	# 3. Compile Agents
	$(VLOG) $(VLOG_FLAGS) $(AGENT_DIR)/apb_driver.sv
	$(VLOG) $(VLOG_FLAGS) $(AGENT_DIR)/apb_monitor.sv
	$(VLOG) $(VLOG_FLAGS) $(AGENT_DIR)/apb_sequencer.sv
	$(VLOG) $(VLOG_FLAGS) $(AGENT_DIR)/apb_agent.sv
	
	# 4. Compile Sequences
	$(VLOG) $(VLOG_FLAGS) $(SEQ_DIR)/apb_base_seq.sv
	$(VLOG) $(VLOG_FLAGS) $(SEQ_DIR)/apb_error_seq.sv
	$(VLOG) $(VLOG_FLAGS) $(SEQ_DIR)/apb_irq_seq.sv
	$(VLOG) $(VLOG_FLAGS) $(SEQ_DIR)/apb_random_seq.sv
	
	# 5. Compile Scoreboard, Coverage, and Environment
	$(VLOG) $(VLOG_FLAGS) $(SCORE_DIR)/apb_scoreboard.sv
	$(VLOG) $(VLOG_FLAGS) $(COV_DIR)/apb_coverage.sv
	$(VLOG) $(VLOG_FLAGS) $(ENV_DIR)/apb_env.sv
	
	# 6. Compile Tests and Top Module
	$(VLOG) $(VLOG_FLAGS) $(TEST_DIR)/apb_base_test.sv
	$(VLOG) $(VLOG_FLAGS) $(TEST_DIR)/error_test.sv
	$(VLOG) $(VLOG_FLAGS) $(TEST_DIR)/irq_test.sv
	$(VLOG) $(VLOG_FLAGS) $(TEST_DIR)/register_test.sv
	$(VLOG) $(VLOG_FLAGS) $(TEST_DIR)/reset_test.sv
	$(VLOG) $(VLOG_FLAGS) $(TEST_DIR)/timer_test.sv
	$(VLOG) $(VLOG_FLAGS) $(TB_DIR)/tb_top.sv

optimize:
	# Questa requires design optimization. 
	# +acc enables full visibility so waveforms are not stripped out by the compiler.
	$(VOPT) +acc tb_top -o top_opt

sim:
	# Run simulation in Command-Line (Batch) Mode for high speed
	$(VSIM) -c top_opt -uvmcontrol=all -do "run -all; quit" +UVM_TESTNAME=$(TEST)

sim_gui:
	# Run simulation and launch the Questa GUI for visual waveform debugging
	$(VSIM) top_opt -uvmcontrol=all -do "add wave -r /*; run -all" +UVM_TESTNAME=$(TEST)