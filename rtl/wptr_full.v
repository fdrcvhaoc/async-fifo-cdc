`timescale 1ns / 1ps

module wptr_full #(
    parameter ADDR_WIDTH = 4
)(
    input  wire                  wclk,
    input  wire                  wrst_n,
    input  wire                  winc,
    input  wire [ADDR_WIDTH:0]   wq2_rptr,
    output reg                   wfull,
    output wire [ADDR_WIDTH-1:0] waddr,
    output reg  [ADDR_WIDTH:0]   wptr
);

    reg  [ADDR_WIDTH:0] wbin;
    wire [ADDR_WIDTH:0] wgray_next;
    wire [ADDR_WIDTH:0] wbin_next;
    wire                wfull_val;

    // Binary and Gray-coded write pointers
    always @(posedge wclk or negedge wrst_n) begin
        if (!wrst_n) begin
            wbin <= {(ADDR_WIDTH+1){1'b0}};
            wptr <= {(ADDR_WIDTH+1){1'b0}};
        end else begin
            wbin <= wbin_next;
            wptr <= wgray_next;
        end
    end

    // Memory write address uses lower ADDR_WIDTH bits of binary pointer
    assign waddr      = wbin[ADDR_WIDTH-1:0];
    assign wbin_next  = wbin + (winc & ~wfull);
    assign wgray_next = (wbin_next >> 1) ^ wbin_next;

    // FIFO is full when next Gray write pointer equals synchronized Gray read pointer
    // with the top two MSBs inverted
    assign wfull_val = (wgray_next == {~wq2_rptr[ADDR_WIDTH:ADDR_WIDTH-1],
                                        wq2_rptr[ADDR_WIDTH-2:0]});

    always @(posedge wclk or negedge wrst_n) begin
        if (!wrst_n)
            wfull <= 1'b0;
        else
            wfull <= wfull_val;
    end

endmodule