// =============================================================================
// soc_top.sv  —  Driver-Monitoring TinyML SoC
// -----------------------------------------------------------------------------
// A pipelined RV32I CPU + boot ROM + RAM + the driver-monitoring NN accelerator,
// on one address-decoded data bus (addr[31]=1 -> accelerator at 0x8000_0000).
// The firmware feeds sensor features to the accelerator, runs inference, and
// stores the predicted driver state to RAM.
// =============================================================================
`default_nettype none

// -------- boot ROM: firmware assembled from firmware/firmware.s --------
module imem (input wire [31:0] addr, output wire [31:0] rdata);
    logic [31:0] mem [0:255];
    integer i;
    initial begin
        for (i = 0; i < 256; i = i + 1) mem[i] = 32'h00000013; // NOP
        mem[ 0]=32'h800000b7; mem[ 1]=32'h00a00113; mem[ 2]=32'h0020a023; mem[ 3]=32'h00800113;
        mem[ 4]=32'h0020a223; mem[ 5]=32'h00a00113; mem[ 6]=32'h0020a423; mem[ 7]=32'h00800113;
        mem[ 8]=32'h0020a623; mem[ 9]=32'h00f00113; mem[10]=32'h0020a823; mem[11]=32'h00a00113;
        mem[12]=32'h0020aa23; mem[13]=32'h00100113; mem[14]=32'h0220a023; mem[15]=32'h0240a183;
        mem[16]=32'hfe018ee3; mem[17]=32'h0280a203; mem[18]=32'h00402023; mem[19]=32'h04e00113;
        mem[20]=32'h0020a023; mem[21]=32'h04800113; mem[22]=32'h0020a223; mem[23]=32'h03e00113;
        mem[24]=32'h0020a423; mem[25]=32'h01600113; mem[26]=32'h0020a623; mem[27]=32'h02d00113;
        mem[28]=32'h0020a823; mem[29]=32'h04200113; mem[30]=32'h0020aa23; mem[31]=32'h00100113;
        mem[32]=32'h0220a023; mem[33]=32'h0240a183; mem[34]=32'hfe018ee3; mem[35]=32'h0280a203;
        mem[36]=32'h00402223; mem[37]=32'h00c00113; mem[38]=32'h0020a023; mem[39]=32'h00a00113;
        mem[40]=32'h0020a223; mem[41]=32'h02000113; mem[42]=32'h0020a423; mem[43]=32'h05200113;
        mem[44]=32'h0020a623; mem[45]=32'h04e00113; mem[46]=32'h0020a823; mem[47]=32'h00c00113;
        mem[48]=32'h0020aa23; mem[49]=32'h00100113; mem[50]=32'h0220a023; mem[51]=32'h0240a183;
        mem[52]=32'hfe018ee3; mem[53]=32'h0280a203; mem[54]=32'h00402423; mem[55]=32'h0000006f;
    end
    assign rdata = mem[addr[9:2]];
endmodule

// -------- data RAM --------
module dmem (input wire clk, input wire [31:0] addr, input wire [31:0] wdata,
             input wire we, output wire [31:0] rdata);
    logic [31:0] mem [0:255];
    integer i; initial for (i = 0; i < 256; i = i + 1) mem[i] = 32'd0;
    assign rdata = mem[addr[9:2]];
    always_ff @(posedge clk) if (we) mem[addr[9:2]] <= wdata;
endmodule

// -------- top --------
module soc_top (input wire clk, input wire rst_n);
    wire [31:0] imem_addr, imem_rdata, dmem_addr, dmem_wdata, dmem_rdata;
    wire        dmem_we;
    wire [31:0] ram_rdata, nn_rdata;

    rv32i_core u_core (.clk, .rst_n, .imem_addr, .imem_rdata,
                       .dmem_addr, .dmem_wdata, .dmem_we, .dmem_rdata);
    imem u_imem (.addr(imem_addr), .rdata(imem_rdata));

    wire is_nn  = dmem_addr[31];
    wire ram_we = dmem_we & ~is_nn;
    wire nn_we  = dmem_we &  is_nn;

    dmem   u_ram (.clk, .addr(dmem_addr), .wdata(dmem_wdata), .we(ram_we), .rdata(ram_rdata));
    dms_nn u_nn  (.clk, .rst_n, .addr(dmem_addr), .wdata(dmem_wdata), .we(nn_we), .rdata(nn_rdata));

    assign dmem_rdata = is_nn ? nn_rdata : ram_rdata;
endmodule

`default_nettype wire
