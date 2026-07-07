// =============================================================================
// dms_nn_tb.sv  —  drives all 180 test vectors through the NN accelerator,
//   confirms hardware == the software model exactly, and reports accuracy.
//   iverilog -g2012 -I rtl -I tb -o sim.out rtl/dms_nn.sv tb/dms_nn_tb.sv
// =============================================================================
`timescale 1ns/1ps
`default_nettype none

module dms_nn_tb;
    localparam int NVEC = 180;

    logic        clk = 1'b0, rst_n, we;
    logic [31:0] addr, wdata, rdata;

    reg [7:0] feat [0:NVEC-1][0:5];   // test features
    reg [1:0] gold [0:NVEC-1];        // software model's verdict
    reg [1:0] lbl  [0:NVEC-1];        // true label

    int hw_sw_match = 0, correct = 0;

    dms_nn dut (.clk, .rst_n, .addr, .wdata, .we, .rdata);
    always #5 clk = ~clk;

    task automatic bwrite(input [31:0] a, input [31:0] d);
        @(posedge clk); addr <= a; wdata <= d; we <= 1'b1;
        @(posedge clk); we <= 1'b0;
    endtask

    task automatic classify(input integer v, output [1:0] pr);
        integer ii;
        for (ii = 0; ii < 6; ii = ii + 1) bwrite(ii*4, {24'b0, feat[v][ii]});
        bwrite(32'h20, 32'h1);            // start inference
        repeat (3) @(posedge clk);        // wait for done
        addr = 32'h28; we = 1'b0; #1;     // read RESULT (combinational)
        pr = rdata;                       // low 2 bits = class
    endtask

    integer v; reg [1:0] p;
    initial begin
        $dumpfile("dms.vcd"); $dumpvars(0, dms_nn_tb);
        `include "dms_vectors.svh"
        we = 0; addr = 0; wdata = 0; rst_n = 0;
        repeat (3) @(posedge clk); rst_n = 1; @(posedge clk);

        for (v = 0; v < NVEC; v = v + 1) begin
            classify(v, p);
            if (p === gold[v]) hw_sw_match = hw_sw_match + 1;
            if (p === lbl[v])  correct     = correct + 1;
        end

        $display("Hardware vs software model : %0d / %0d exact match", hw_sw_match, NVEC);
        $display("Accuracy vs true labels    : %0d / %0d  (%0.1f%%)",
                 correct, NVEC, 100.0*correct/NVEC);
        if (hw_sw_match == NVEC) $display(">>> ALL TESTS PASSED <<<");
        else                     $display(">>> HW/SW MISMATCH on %0d vectors <<<", NVEC - hw_sw_match);
        $finish;
    end
endmodule

`default_nettype wire
