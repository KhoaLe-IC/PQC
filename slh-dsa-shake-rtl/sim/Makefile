# Icarus Verilog regression for the WOTS accelerator (plain Verilog-2005).
#   make vectors        regenerate golden vectors from scripts/wots_ref.py
#   make shake          SHAKE256 service vs hashlib          (works now)
#   make base_w         your wots_base_w.v
#   make lane           your wots_chain_lane.v + SHAKE service
#   make controller     controller unit test with mock lanes/hash responder
#   make system         full AXI top, LANES=n NOSTALL=1 optional
#   make avalon         full Avalon top (Cyclone II flow), LANES=n
#   make regression_axi / regression_avalon   use the firmware vectors, one START per job
#   make xsim_axi / xsim_avalon                same regression with Vivado Simulator
#   make lint           Verilator lint of the AXI and Avalon tops
#   make all            everything
# USER_DIR selects where the three student modules are read from.

USER_DIR ?= ../rtl/wots
LANES    ?= 2
NJOBS    ?= 4
BUILD    ?= build

INC   = -I../rtl/include -I../rtl/third_party/keccak-mlkem -I../tb -Ivectors
IVF   = -g2005 $(INC)
KEC   = $(wildcard ../rtl/third_party/keccak-mlkem/*.v)
SVC   = ../rtl/shake/shake256_service.v $(KEC)
USER  = $(USER_DIR)/wots_base_w.v $(USER_DIR)/wots_chain_lane.v $(USER_DIR)/wots_controller.v
ENG   = ../rtl/common/sdp_ram.v ../rtl/wots/wots_hash_mux.v ../rtl/wots/wots_engine.v $(USER) $(SVC)
SOC   = ../rtl/soc/wots_frame_rx.v ../rtl/soc/wots_frame_tx.v ../rtl/soc/wots_accel_core.v
DEFS  = $(if $(NOSTALL),-DTB_NO_STALL) -DTB_NUM_LANES=$(LANES)

FW_VECTORS := $(BUILD)/firmware_vectors
VIVADO_BIN ?= $(HOME)/Xilinx/Vivado/2023.2/bin

.PHONY: all vectors shake base_w lane controller system avalon lint clean \
        firmware_headers firmware_vectors regression_axi regression_avalon xsim_axi xsim_avalon

all: shake base_w lane controller system avalon lint

vectors:
	python3 -I ../scripts/gen_vectors.py $(NJOBS)

vectors/vec_cfg.vh:
	python3 -I ../scripts/gen_vectors.py $(NJOBS)

$(BUILD):
	mkdir -p $(BUILD)

shake: vectors/vec_cfg.vh | $(BUILD)
	iverilog $(IVF) -o $(BUILD)/shake.vvp ../tb/tb_shake256_service.v $(SVC)
	vvp -n $(BUILD)/shake.vvp

base_w: vectors/vec_cfg.vh | $(BUILD)
	iverilog $(IVF) -o $(BUILD)/base_w.vvp ../tb/tb_wots_base_w.v $(USER_DIR)/wots_base_w.v
	vvp -n $(BUILD)/base_w.vvp

lane: vectors/vec_cfg.vh | $(BUILD)
	iverilog $(IVF) -o $(BUILD)/lane.vvp ../tb/tb_wots_chain_lane.v $(USER_DIR)/wots_chain_lane.v $(SVC)
	vvp -n $(BUILD)/lane.vvp

controller: | $(BUILD)
	python3 -I ../scripts/gen_controller_vectors.py
	iverilog $(IVF) -DTB_NUM_LANES=$(LANES) -s tb_wots_controller -o $(BUILD)/controller.vvp \
	    ../tb/tb_wots_controller.v $(USER_DIR)/wots_controller.v $(USER_DIR)/wots_base_w.v ../rtl/common/sdp_ram.v
	vvp -n $(BUILD)/controller.vvp

system: vectors/vec_cfg.vh | $(BUILD)
	iverilog $(IVF) $(DEFS) -o $(BUILD)/system.vvp ../tb/tb_wots_accel_axi.v \
	    ../rtl/soc/wots_accel_axi.v $(SOC) $(ENG)
	vvp -n $(BUILD)/system.vvp

avalon: vectors/vec_cfg.vh | $(BUILD)
	iverilog $(IVF) -DTB_NUM_LANES=$(LANES) -o $(BUILD)/avalon.vvp ../tb/tb_wots_accel_avalon.v \
	    ../rtl/soc/wots_accel_avalon.v $(SOC) $(ENG)
	vvp -n $(BUILD)/avalon.vvp

# Generate the deterministic C fixtures used by the board applications.
FIRMWARE_GENERATORS = ../scripts/gen_regression_vectors.py ../scripts/gen_vectors.py ../scripts/wots_ref.py

firmware_headers: ../sw/wots_kv260_regression_vectors.h ../sw/vectors.h

../sw/wots_kv260_regression_vectors.h: $(FIRMWARE_GENERATORS)
	python3 ../scripts/gen_regression_vectors.py $@

../sw/vectors.h: $(FIRMWARE_GENERATORS)
	python3 ../scripts/gen_regression_vectors.py $@ --sram

firmware_vectors: firmware_headers
	python3 ../scripts/export_regression_memh.py ../sw/wots_kv260_regression_vectors.h \
	    ../sw/vectors.h "$(FW_VECTORS)"

regression_axi regression_avalon: regression_%: firmware_vectors | $(BUILD)
	iverilog $(IVF) $(DEFS) -I"$(FW_VECTORS)" -DTB_FIRMWARE_REGRESSION \
	    -s tb_wots_accel_$* -o "$(BUILD)/regression_$*.vvp" ../tb/tb_wots_accel_$*.v \
	    ../rtl/soc/wots_accel_$*.v $(SOC) $(ENG)
	vvp -n "$(BUILD)/regression_$*.vvp" "+WOTS_VECTOR_DIR=$(abspath $(FW_VECTORS))"

xsim_axi xsim_avalon: xsim_%: firmware_vectors | $(BUILD)
	mkdir -p "$(BUILD)/firmware_xsim_$*"
	cd "$(BUILD)/firmware_xsim_$*" && "$(VIVADO_BIN)/xvlog" \
	    -i "$(abspath ../rtl/include)" -i "$(abspath ../rtl/third_party/keccak-mlkem)" \
	    -i "$(abspath ../tb)" -i "$(abspath $(FW_VECTORS))" \
	    -d TB_FIRMWARE_REGRESSION -d TB_NUM_LANES=$(LANES) \
	    $(if $(NOSTALL),-d TB_NO_STALL) \
	    $(abspath ../tb/tb_wots_accel_$*.v ../rtl/soc/wots_accel_$*.v $(SOC) $(ENG))
	cd "$(BUILD)/firmware_xsim_$*" && "$(VIVADO_BIN)/xelab" tb_wots_accel_$* -s firmware_$*
	cd "$(BUILD)/firmware_xsim_$*" && "$(VIVADO_BIN)/xsim" firmware_$* --runall \
	    -testplusarg "WOTS_VECTOR_DIR=$(abspath $(FW_VECTORS))" --log simulate.log
	grep -Fq "PASS tb_wots_accel_$*:" "$(BUILD)/firmware_xsim_$*/simulate.log"

lint:
	verilator --lint-only -Wall -Wno-fatal -Wno-DECLFILENAME -Wno-EOFNEWLINE -Wno-CASEINCOMPLETE -Wno-UNUSEDSIGNAL -Wno-UNUSEDPARAM \
	    -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC -Wno-PINCONNECTEMPTY $(INC) \
	    --top-module wots_accel_axi ../rtl/soc/wots_accel_axi.v $(SOC) $(ENG)
	verilator --lint-only -Wall -Wno-fatal -Wno-DECLFILENAME -Wno-EOFNEWLINE -Wno-CASEINCOMPLETE -Wno-UNUSEDSIGNAL -Wno-UNUSEDPARAM \
	    -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC -Wno-PINCONNECTEMPTY $(INC) \
	    --top-module wots_accel_avalon ../rtl/soc/wots_accel_avalon.v $(SOC) $(ENG)

clean:
	rm -rf $(BUILD)
