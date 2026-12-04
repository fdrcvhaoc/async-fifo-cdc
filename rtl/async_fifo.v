`timescale 1ns / 1ps

module async_fifo #(
    parameter DATA_WIDTH = 8,
    parameter ADDR_WIDTH = 4
)(
    input  wire                  wclk,
    input  wire                  wrst_n,
    input  wire                  winc,
    input  wire [DATA_WIDTH-1:0] wdata,
    output wire                  wfull,

    input  wire                  rclk,
    input  wire                  rrst_n,
    input  wire                  rinc,
    output wire [DATA_WIDTH-1:0] rdata,
    output wire                  rempty
);

    wire [ADDR_WIDTH-1:0] waddr, raddr;
    wire [ADDR_WIDTH:0]   wptr, rptr;
    wire [ADDR_WIDTH:0]   wq2_rptr, rq2_wptr;

    // Synchronize read pointer into write clock domain
    two_ff_sync #(
        .WIDTH(ADDR_WIDTH + 1)
    ) sync_r2w (
        .clk   (wclk),
        .rst_n (wrst_n),
        .d_in  (rptr),
        .q_out (wq2_rptr)
    );

    // Synchronize write pointer into read clock domain
    two_ff_sync #(
        .WIDTH(ADDR_WIDTH + 1)
    ) sync_w2r (
        .clk   (rclk),
        .rst_n (rrst_n),
        .d_in  (wptr),
        .q_out (rq2_wptr)
    );

    // Dual-port FIFO memory array
    fifomem #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) fifomem_inst (
        .wclk   (wclk),
        .wclken (winc),
        .wfull  (wfull),
        .waddr  (waddr),
        .wdata  (wdata),
        .raddr  (raddr),
        .rdata  (rdata)
    );

    // Read pointer and empty flag logic
    rptr_empty #(
        .ADDR_WIDTH(ADDR_WIDTH)
    ) rptr_empty_inst (
        .rclk     (rclk),
        .rrst_n   (rrst_n),
        .rinc     (rinc),
        .rq2_wptr (rq2_wptr),
        .rempty   (rempty),
        .raddr    (raddr),
        .rptr     (rptr)
    );

    // Write pointer and full flag logic
    wptr_full #(
        .ADDR_WIDTH(ADDR_WIDTH)
    ) wptr_full_inst (
        .wclk     (wclk),
        .wrst_n   (wrst_n),
        .winc     (winc),
        .wq2_rptr (wq2_rptr),
        .wfull    (wfull),
        .waddr    (waddr),
        .wptr     (wptr)
    );

endmodule
