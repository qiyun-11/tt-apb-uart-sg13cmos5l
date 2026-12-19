`default_nettype none
module tt_um_sl_apb_uart (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire ena,
    input  wire clk,
    input  wire rst_n
);
    localparam IDLE = 2'd0, SETUP = 2'd1, ACCESS = 2'd2;
    reg [1:0] state;
    reg [11:0] addr;
    reg [3:0] strobes;
    reg [31:0] write_data, read_data;
    reg write_op, error;
    wire [2:0] op = uio_in[5:3];
    wire ready = ena && rst_n && state == IDLE;
    wire [31:0] prdata;
    wire pready, pslverr, tx;

    assign uio_oe = ena ? 8'hc2 : 8'h00;
    assign uio_out = {error, ready, 4'b0, tx, 1'b0};
    // With valid low, op[1:0] selects a byte of the last read snapshot.
    assign uo_out = read_data[op[1:0]*8 +: 8];

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
            addr <= 0;
            strobes <= 0;
            write_data <= 0;
            read_data <= 0;
            write_op <= 0;
            error <= 0;
        end else begin
            case (state)
                IDLE: if (ena && uio_in[2]) begin
                    case (op)
                        3'd0: addr[7:0] <= ui_in;
                        3'd1: {strobes, addr[11:8]} <= ui_in;
                        3'd2: write_data[7:0] <= ui_in;
                        3'd3: write_data[15:8] <= ui_in;
                        3'd4: write_data[23:16] <= ui_in;
                        3'd5: write_data[31:24] <= ui_in;
                        3'd6, 3'd7: begin
                            write_op <= op[0];
                            state <= SETUP;
                        end
                    endcase
                end
                SETUP: state <= ACCESS;
                ACCESS: if (pready) begin
                    error <= pslverr;
                    if (!write_op)
                        read_data <= prdata;
                    state <= IDLE;
                end
                default: state <= IDLE;
            endcase
        end
    end

    apb_uart peripheral (
        .PCLK(clk), .PRESETn(rst_n), .PSEL(state != IDLE),
        .PENABLE(state == ACCESS), .PWRITE(write_op),
        .PADDR(addr), .PSTRB(write_op ? strobes : 4'b0),
        .PWDATA(write_data), .PRDATA(prdata),
        .PREADY(pready), .PSLVERR(pslverr),
        .rx(uio_in[0]), .tx(tx)
    );
endmodule
`default_nettype wire
