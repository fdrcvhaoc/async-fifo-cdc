`timescale 1ns / 1ps

module two_ff_sync #(
    parameter WIDTH = 5
)(
    input  wire             clk,
    input  wire             rst_n,
    input  wire [WIDTH-1:0] d_in,
    output wire [WIDTH-1:0] q_out
);

    (* ASYNC_REG = "TRUE" *) reg [WIDTH-1:0] sync_reg1;
    (* ASYNC_REG = "TRUE" *) reg [WIDTH-1:0] sync_reg2;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sync_reg1 <= {WIDTH{1'b0}};
            sync_reg2 <= {WIDTH{1'b0}};
        end else begin
            sync_reg1 <= d_in;
            sync_reg2 <= sync_reg1;
        end
    end

    assign q_out = sync_reg2;

endmodule