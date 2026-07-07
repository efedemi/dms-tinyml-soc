# Driver-Monitoring TinyML SoC — build shortcuts
IV := iverilog -g2012

model:        ## Train + quantize the net, regenerate the weight ROM and vectors
	python model/train.py

accel:        ## Accelerator vs software model (180 vectors)
	$(IV) -I rtl -I tb -o a.out rtl/dms_nn.sv tb/dms_nn_tb.sv
	vvp a.out

soc:          ## Full SoC: CPU drives the accelerator
	$(IV) -I rtl -o s.out rtl/rv32i_core.sv rtl/dms_nn.sv rtl/soc_top.sv tb/soc_tb.sv
	vvp s.out

firmware:     ## Re-assemble firmware.s -> hex
	python tools/assemble.py firmware/firmware.s > firmware/firmware.hex

sim: accel soc

clean:
	rm -f a.out s.out *.vcd *.log

.PHONY: model accel soc firmware sim clean
