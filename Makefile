TOP      = NPD_Ultra_Smart_TB
RTL_SRCS = rtl/CountLeadingZeros.v rtl/VLNPD_Std.v rtl/NPD_Std_Baseline.v
TB_SRCS  = tb/NPD_Ultra_Smart_TB.v

.PHONY: all sim lint clean

all: sim

sim:
	@chmod +x scripts/run_sim.sh
	@./scripts/run_sim.sh

lint:
	verilator --lint-only -Wall $(RTL_SRCS) --top-module VLNPD_Std

clean:
	rm -rf sim_build *.vcd *.vvp
