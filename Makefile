SHELL := /bin/bash
.SHELLFLAGS := -eo pipefail -c
.DEFAULT_GOAL := help
.DELETE_ON_ERROR:
MAKEFLAGS += --no-builtin-rules

NVC       ?= /usr/local/bin/nvc
VERILATOR ?= /usr/local/bin/verilator
CXX       ?= g++
CXXFLAGS  ?= -O3

N       ?= 32
M       ?= 64
MAXTIME ?= 1000
ifeq ($(origin SEED),undefined)
SEED := $(shell date +%s)
endif

V       ?= 0

Q := $(if $(filter 1,$(V)),,@)

ROOT  := $(patsubst %/,%,$(dir $(realpath $(firstword $(MAKEFILE_LIST)))))
BUILD ?= $(ROOT)/build

RTL_VHDL    := $(ROOT)/rtl/vhdl
RTL_VERILOG := $(ROOT)/rtl/verilog
TB_VHDL     := $(ROOT)/tb/vhdl
TB_VERILOG  := $(ROOT)/tb/verilog

GEN_SRC := $(ROOT)/generator/multiply_tree.cpp
GEN_BIN := $(BUILD)/bin/multiply_tree
GEN     := $(BUILD)/gen/$(N)x$(M)
SIM     := $(BUILD)/sim

NVC_FLAGS       := --std=2008
VERILATOR_FLAGS := --binary --trace --trace-structs -j 0

VHDL_COMMON := $(RTL_VHDL)/wire.vhd $(RTL_VHDL)/libs.vhd $(RTL_VHDL)/mutex.vhd \
               $(RTL_VHDL)/ha.vhd $(RTL_VHDL)/fa.vhd
VHDL_MUL    := $(VHDL_COMMON) $(GEN)/dadda.vhd $(GEN)/wallace.vhd $(RTL_VHDL)/mul.vhd \
               $(TB_VHDL)/test_multiply.vhd
VHDL_ADD    := $(VHDL_COMMON) $(RTL_VHDL)/cla.vhd $(RTL_VHDL)/cra.vhd $(RTL_VHDL)/csa.vhd \
               $(RTL_VHDL)/add.vhd $(TB_VHDL)/test_adder.vhd

VERILOG_COMMON := $(RTL_VERILOG)/mutex.sv $(RTL_VERILOG)/ha.sv $(RTL_VERILOG)/fa.sv
VERILOG_MUL    := $(VERILOG_COMMON) $(GEN)/dadda.sv $(GEN)/wallace.sv $(RTL_VERILOG)/mul.sv \
                  $(TB_VERILOG)/test_multiply.sv
VERILOG_ADD    := $(VERILOG_COMMON) $(RTL_VERILOG)/cla.sv $(RTL_VERILOG)/add.sv \
                  $(TB_VERILOG)/test_adder.sv

CONFIGS := vhdl-dadda vhdl-wallace vhdl-add vhdl-sub \
           verilog-dadda verilog-wallace verilog-add verilog-sub

.PHONY: check generator tool clean help $(CONFIGS)

check: $(CONFIGS)

generator: $(GEN_BIN)

$(GEN_BIN): $(GEN_SRC)
	@mkdir -p $(@D)
	@echo 'CXX   $(notdir $@)'
	$(Q)$(CXX) $(CXXFLAGS) -o $@ $<

$(GEN)/%.vhd $(GEN)/%.sv: $(GEN_BIN)
	@mkdir -p $(@D)
	@echo 'GEN   $* $(N)x$(M)'
	$(Q)cd $(@D) && $(GEN_BIN) $* $(N) $(M) > $*.log

vhdl_config = printf '%s\n' 'library ieee;' 'use ieee.std_logic_1164.all;' 'use ieee.numeric_std.all;' '' \
  'package configure is' '  constant XLEN : integer := $(N);' '  constant YLEN : integer := $(M);' \
  '  constant SEED : integer := $(SEED);' "  constant TYP  : std_logic := '$(1)';" 'end package;' > configure.vhd

verilog_config = printf '%s\n' 'package configure;' '  timeunit 1ps;' '  timeprecision 1ps;' '' \
  '  parameter XLEN = $(N);' '  parameter YLEN = $(M);' '  $(2) TYP = $(1);' \
  '  integer MAXTIME = $(MAXTIME);' '  integer SEED = $(SEED);' 'endpackage' > configure.sv

report = if grep -q 'TEST FAILED' sim.log; then echo "$@: FAILED ($(SIM)/$@/sim.log)"; exit 1; fi; echo "$@: PASSED"

define vhdl_rule
$(1): $(2)
	@echo 'SIM   $$@ N=$(N) M=$(M) MAXTIME=$(MAXTIME) SEED=$(SEED)'
	$(Q)rm -rf $(SIM)/$$@ && mkdir -p $(SIM)/$$@
	$(Q)cd $(SIM)/$$@ && \
	$$(call vhdl_config,$(4)) && \
	$(NVC) $(NVC_FLAGS) -a configure.vhd $(2) -e $(3) -r --stop-time=$(MAXTIME)ps --wave=$(5).fst | tee sim.log && \
	$$(report)
endef

define verilog_rule
$(1): $(2)
	@echo 'SIM   $$@ N=$(N) M=$(M) MAXTIME=$(MAXTIME) SEED=$(SEED)'
	$(Q)rm -rf $(SIM)/$$@ && mkdir -p $(SIM)/$$@
	$(Q)cd $(SIM)/$$@ && \
	$$(call verilog_config,$(4),$(5)) && \
	$(VERILATOR) $(VERILATOR_FLAGS) --top-module $(3) configure.sv $(2) > /dev/null && \
	obj_dir/V$(3) | tee sim.log && \
	$$(report)
endef

$(eval $(call vhdl_rule,vhdl-dadda,$(VHDL_MUL),test_multiply,0,dadda))
$(eval $(call vhdl_rule,vhdl-wallace,$(VHDL_MUL),test_multiply,1,wallace))
$(eval $(call vhdl_rule,vhdl-add,$(VHDL_ADD),test_adder,0,add))
$(eval $(call vhdl_rule,vhdl-sub,$(VHDL_ADD),test_adder,1,sub))
$(eval $(call verilog_rule,verilog-dadda,$(VERILOG_MUL),test_multiply,0,parameter))
$(eval $(call verilog_rule,verilog-wallace,$(VERILOG_MUL),test_multiply,1,parameter))
$(eval $(call verilog_rule,verilog-add,$(VERILOG_ADD),test_adder,0,logic))
$(eval $(call verilog_rule,verilog-sub,$(VERILOG_ADD),test_adder,1,logic))

tool:
	BUILD=$(BUILD) $(ROOT)/scripts/install-nvc.sh
	BUILD=$(BUILD) $(ROOT)/scripts/install-verilator.sh

clean:
	rm -rf $(BUILD)

help:
	@echo 'Targets:'
	@echo '  vhdl-dadda vhdl-wallace vhdl-add vhdl-sub'
	@echo '  verilog-dadda verilog-wallace verilog-add verilog-sub'
	@echo '              one simulation'
	@echo '  check       all simulations'
	@echo '  generator   build the tree multiplier generator'
	@echo '  tool        install NVC and Verilator (needs root)'
	@echo '  clean       remove $(BUILD)'
	@echo 'Variables:'
	@echo '  N=$(N) M=$(M) MAXTIME=$(MAXTIME) SEED=<unix time> BUILD=$(BUILD) V=$(V)'
	@echo '  NVC=$(NVC) VERILATOR=$(VERILATOR)'
