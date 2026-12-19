module uart (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [15:0] baud_div,

    // 物理接口
    input  wire        uart_rx,
    output wire        uart_tx,

    // TX FIFO
    input  wire [7:0]  tx_data,
    input  wire        tx_wrreq,
    output wire        tx_full,
    output wire        tx_empty,
    output wire        tx_busy,

    // RX FIFO
    output wire [7:0]  rx_data,
    input  wire        rx_rdreq,
    output wire        rx_full,
    output wire        rx_empty,
    output wire        rx_busy,

    // 错误管理
    output reg         frame_err,
    output reg         overrun_err,//一个新字节接收完成，但 RX FIFO 已满，无法写入
    input  wire        clear_frame_err,
    input  wire        clear_overrun_err
);
    wire [7:0] rx_out;

    wire [7:0] tx_fifo_q;


    wire tx_fifo_wrreq = tx_wrreq && !tx_full;
    wire tx_fifo_rdreq = !tx_empty && !tx_busy;
    wire rx_done;

    wire rx_fifo_wrreq = rx_done && !rx_full;
    wire rx_fifo_rdreq = !rx_empty && rx_rdreq;

    wire frame_err_pulse;

    UART_FIFO TX_FIFO (
        .aclr ( ~rst_n ),
        .clock ( clk ),
        .data ( tx_data ),
        .rdreq ( tx_fifo_rdreq ),
        .wrreq ( tx_fifo_wrreq ),
        .empty ( tx_empty ),
        .full ( tx_full ),
        .q ( tx_fifo_q ),
        .usedw ()
	);
    UART_FIFO RX_FIFO (
        .aclr ( ~rst_n ),
        .clock ( clk ),
        .data ( rx_out ),
        .rdreq ( rx_fifo_rdreq ),
        .wrreq ( rx_fifo_wrreq ),
        .empty ( rx_empty ),
        .full ( rx_full ),
        .q ( rx_data ),
        .usedw ()
	);

    uart_tx uart_tx_inst (
        .clk      (clk),
        .rst      (rst_n),
        .tx_data  (tx_fifo_q),
        .tx_start (tx_fifo_rdreq),//tx现在已经是接受启动请求的同一拍锁存数据,FIFO 已确认开启了 Show-ahead,
                                  //在这个上升沿，TX 锁存旧队头，FIFO 同时弹出旧队头，时序正好匹配
        .uart_tx  (uart_tx),
        .tx_busy  (tx_busy),
        .baud_div (baud_div)
    );

    uart_rx uart_rx_inst (
        .clk      (clk),
        .rst      (rst_n),
        .uart_rx  (uart_rx),
        .rx_data  (rx_out),
        .rx_done  (rx_done),
        .rx_busy  (rx_busy),
        .frame_err(frame_err_pulse),
        .baud_div (baud_div)
    );
    always @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            frame_err <= 1'b0;
            overrun_err <= 1'b0;
        end
        else begin
            if(frame_err_pulse) frame_err <= frame_err_pulse;
            else if(clear_frame_err) frame_err <= 1'b0;
            if (rx_full && rx_done) overrun_err <= 1'b1;
            else if (clear_overrun_err) overrun_err <= 1'b0;
        end
    end
endmodule
