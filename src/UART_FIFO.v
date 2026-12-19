// Keep the original Quartus wrapper interface for both UART instances.
module UART_FIFO (
    input wire aclr,
    input wire clock,
    input wire [7:0] data,
    input wire rdreq,
    input wire wrreq,
    output wire empty,
    output wire full,
    output wire [7:0] q,
    output wire [3:0] usedw
);
    wire [4:0] count;
    assign usedw = count[3:0];

    fifo_16x8 fifo (
        .clk(clock),
        .rst_n(~aclr),
        .wrreq(wrreq),
        .data(data),
        .rdreq(rdreq),
        .q(q),
        .empty(empty),
        .full(full),
        .usedw(count)
    );
endmodule
