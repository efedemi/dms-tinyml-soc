// =============================================================================
// soc_tb.sv  —  boots the SoC and checks the CPU-driven inference results
//   The firmware classifies three feature vectors on the NN accelerator and
//   writes the driver-state verdicts to RAM: expect 0 (ALERT), 1 (DROWSY),
//   2 (DISTRACTED).
//   iverilog -g2012 -I rtl -o sim.out rtl/rv32i_core.sv rtl/dms_nn.sv rtl/soc_top.sv tb/soc_tb.sv
// =============================================================================
`timescale 1ns/1ps
`default_nettype none

module soc_tb;
    logic clk = 1'b0, rst_n;
    int errors = 0, checks = 0;

    soc_top dut (.clk, .rst_n);
    always #5 clk = ~clk;

    task automatic chk(input [31:0] act, input [31:0] exp, input string label);
        checks++;
        if (act === exp) $display("[ pass] %-22s = %0d", label, act);
        else begin errors++; $display("[FAIL ] %-22s = %0d (expected %0d)", label, act, exp); end
    endtask

    initial begin
        $dumpfile("soc.vcd"); $dumpvars(0, soc_tb);
        rst_n = 0; repeat (3) @(posedge clk); rst_n = 1;
        repeat (600) @(posedge clk);   // run firmware to completion

        $display("CPU drove the NN accelerator; driver-state verdicts in RAM:");
        chk(dut.u_ram.mem[0], 32'd0, "vec0 -> ALERT (0)");
        chk(dut.u_ram.mem[1], 32'd1, "vec1 -> DROWSY (1)");
        chk(dut.u_ram.mem[2], 32'd2, "vec2 -> DISTRACTED (2)");

        $display("\n==== %0d checks, %0d failure(s) ====", checks, errors);
        if (errors == 0) $display(">>> ALL TESTS PASSED <<<");
        else             $display(">>> %0d TEST(S) FAILED <<<", errors);
        $finish;
    end
endmodule

`default_nettype wire
