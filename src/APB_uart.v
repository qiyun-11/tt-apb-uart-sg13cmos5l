module apb_uart (
    input wire PCLK,
    input wire PRESETn,
    input wire PSEL,
    input wire PENABLE,
    input wire PWRITE,
    input wire [3:0] PSTRB,
    input wire [11:0] PADDR,
    input wire [31:0] PWDATA,
    output reg [31:0] PRDATA,
    output wire PREADY,
    output wire PSLVERR,

    input wire rx,
    output wire tx
);
//APB 握手及地址译码
    localparam [11:0] REG_STATUS = 12'h000;
    localparam [11:0] REG_DATA = 12'h004;
    localparam [11:0] REG_BAUDDIV = 12'h008;
    localparam [11:0] REG_CTRL = 12'h00C;

    assign PREADY  = 1'b1;

    wire apb_done = PSEL && PENABLE && PREADY;
    wire wr_ok = apb_done && PWRITE && !PSLVERR;
    wire rd_ok = apb_done && !PWRITE && !PSLVERR;


    wire tx_full;
    wire tx_empty;
    wire tx_busy;
    wire rx_full;
    wire rx_empty;
    wire rx_busy;
    wire frame_err;
    wire overrun_err;

    wire tx_full_err = PWRITE && (PADDR == REG_DATA) && tx_full;
    wire tx_empty_err = PWRITE && (PADDR == REG_DATA) && tx_empty;
    wire tx_busy_err = PWRITE && (PADDR == REG_DATA) && tx_busy;
    wire rx_empty_err = !PWRITE && (PADDR == REG_DATA) && rx_empty;
    wire rx_busy_err = !PWRITE && (PADDR == REG_DATA) && rx_busy;
    wire rx_full_err = !PWRITE && (PADDR == REG_DATA) && rx_full;


    wire wr_err = PWRITE && (PADDR == REG_STATUS);
    wire addr_err = {PADDR != REG_STATUS && PADDR != REG_DATA && PADDR != REG_BAUDDIV && PADDR != REG_CTRL};

    reg [15:0] baud_div;

    wire [31:0] status = {26'd0,rx_busy,rx_empty,rx_full,tx_busy,tx_empty,tx_full};
    wire [15:0] baud_div_next = {
        PSTRB[1] ? PWDATA[15:8] : baud_div[15:8],
        PSTRB[0] ? PWDATA[7:0]  : baud_div[7:0]
    };

    wire baud_div_err = PWRITE &&
                    (PADDR == REG_BAUDDIV) &&
                    ((baud_div_next == 16'd0) || (baud_div_next == 16'd1));

    assign PSLVERR = apb_done && (tx_full_err || rx_empty_err || wr_err || addr_err || baud_div_err);

    wire wr_data = (wr_ok && PADDR == REG_DATA && PWRITE);
    wire wr_bauddiv = (wr_ok && PADDR == REG_BAUDDIV && PWRITE);
//写入时序块
    always @(posedge PCLK or negedge PRESETn) begin
        if(!PRESETn) begin
            baud_div <= 16'd0;
        end
        else if(wr_bauddiv) begin
            baud_div <= baud_div_next;
        end
    end
//读取组合块
    wire [7:0] rx_data;
    always @(*) begin
        case (PADDR)
            REG_STATUS: PRDATA = status;
            REG_DATA: PRDATA = rx_empty ? 32'd0 : {24'd0, rx_data};
            REG_BAUDDIV: PRDATA = {16'd0, baud_div};
            REG_CTRL: PRDATA = {30'd0, overrun_err, frame_err};
            default: PRDATA = 32'd0;
        endcase
    end
//控制信号生成
    wire [7:0] tx_data = PWDATA[7:0];
    wire tx_wrreq = (wr_data && PSTRB[0]);
    wire rx_rdreq = {PADDR == REG_DATA && rd_ok};
    wire clear_frame_err = (PADDR == REG_CTRL && PWRITE && wr_ok && PSTRB[0] && PWDATA[0]);
    wire clear_overrun_err = (PADDR == REG_CTRL && PWRITE && wr_ok && PSTRB[0] && PWDATA[1]);

//uart模块接线
    uart dut(
        .clk(PCLK),
        .rst_n(PRESETn),
        .baud_div(baud_div),
        .uart_rx(rx),
        .uart_tx(tx),
        .tx_data(tx_data),
        .tx_wrreq(tx_wrreq),
        .tx_full(tx_full),
        .tx_empty(tx_empty),
        .tx_busy(tx_busy),
        .rx_data(rx_data),
        .rx_rdreq(rx_rdreq),
        .rx_full(rx_full),
        .rx_empty(rx_empty),
        .rx_busy(rx_busy),
        .frame_err(frame_err),
        .overrun_err(overrun_err),
        .clear_frame_err(clear_frame_err),
        .clear_overrun_err(clear_overrun_err)
    );
endmodule