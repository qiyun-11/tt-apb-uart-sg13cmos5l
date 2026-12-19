module uart_tx (
    input wire clk,
    input wire rst,
    input wire [7:0] tx_data,
    input wire [15:0] baud_div,//tx分频系数
    input wire tx_start,
    output reg uart_tx,
    output reg tx_busy
);
    reg [8:0] tx_shift;
    reg tx_state;
    reg [15:0] cnt;
    reg [4:0] bit_cnt;
    //reg tx_start_d;
    //reg tx_req;
    reg [15:0] TICK_CNT;
    
    //localparam TICK_CNT = 9'd434;
    localparam IDLE         = 1'b0,
               DATA        = 1'b1;

    wire tx_ok = (tx_state == IDLE && !tx_busy);
    wire tx_accept_start = tx_start && tx_ok;

    always @(posedge clk or negedge rst) begin
        if(!rst)begin
            tx_state <= IDLE;
            tx_shift <= 9'd0;
            cnt <= 16'd0;
            bit_cnt <= 5'd0;
            uart_tx <= 1'b1;
            //tx_start_d <= 1'b0;
            //tx_req <= 1'b0;
            tx_busy <= 1'b0;
            TICK_CNT <= 16'd0;
        end
        else begin
            case (tx_state)
                IDLE:begin
                    tx_busy <= 1'b0;
                    if(tx_accept_start) begin
                        tx_busy <= 1'b1;
                        uart_tx <= 1'b0;
                        tx_shift <= {1'b1, tx_data};
                        TICK_CNT <= baud_div;
                        cnt <= 16'd0;
                        bit_cnt <= 5'd0;
                        tx_state <= DATA;
                    end
                end
                DATA:begin
                    tx_busy <= 1'b1;
                    cnt <= cnt + 1'b1;
                    if(cnt==TICK_CNT-1)begin
                        if(bit_cnt==5'd9) begin
                            tx_state <= IDLE;
                            tx_busy <= 1'b0;
                        end
                        else begin
                            cnt <= 16'd0;
                            uart_tx <= tx_shift[0];
                            tx_shift <= tx_shift >> 1;
                            bit_cnt <= bit_cnt + 1'b1;
                        end
                    end
                end
                //STOP:begin
                //    tx_busy <= 1'b0;
                //    tx_state <= IDLE;
                //end
                default:tx_state <= IDLE;
            endcase
        end
    end
endmodule

