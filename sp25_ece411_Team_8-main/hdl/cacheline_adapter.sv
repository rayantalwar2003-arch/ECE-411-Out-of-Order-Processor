module cacheline_adapter
import types::*;
(
    input   logic           clk,
    input   logic           rst,

    input   logic   [31:0]  dfp_addr,
    input   logic           dfp_read,
    input   logic           dfp_write,
    output  logic   [255:0] dfp_rdata,
    input   logic   [255:0] dfp_wdata,
    output  logic           dfp_resp,

    output  logic   [31:0]  bmem_addr,
    output  logic           bmem_read,
    output  logic           bmem_write,
    input   logic   [63:0]  bmem_rdata,
    output  logic   [63:0]  bmem_wdata,
    input   logic   [31:0]  bmem_raddr,
    input   logic           bmem_ready,
    input   logic           bmem_rvalid,
    input   logic           br_mispred,
    output  logic           mem_busy
);

    logic [1:0]     burst_counter;
    logic [255:0]   rbuffer;
    adapter_state_t state, state_next;

    logic [31:0] dummy;
    logic        mispred_flag;

    logic   [31:0]  dfp_addr_reg;
    logic   [255:0] dfp_wdata_reg;
    
    assign mem_busy = (state != S_A_IDLE || dfp_read || dfp_write);

    always_ff @(posedge clk) begin
        if (rst) begin
            state     <= S_A_IDLE;
            burst_counter <= '0;
            rbuffer   <= '0;
            mispred_flag <= '0;

            dfp_addr_reg  <= '0;
            dfp_wdata_reg <= '0;
        end 
        else begin
            if (br_mispred && (state != S_A_IDLE || dfp_read || dfp_write)) mispred_flag <= '1;
            state <= state_next;

            if (state == S_A_IDLE && !br_mispred && dfp_write) begin
                dfp_addr_reg  <= dfp_addr;
                dfp_wdata_reg <= dfp_wdata;
            end 
            
            if (state == S_RESP) begin
                dfp_addr_reg  <= '0;
                dfp_wdata_reg <= '0;
            end

            if (state == S_RBURST && bmem_rvalid && bmem_ready) begin
                rbuffer[burst_counter*64 +: 64] <= bmem_rdata;
                burst_counter <= burst_counter + 2'd1;
            end 
            else if (state == S_WBURST && bmem_ready) burst_counter <= burst_counter + 2'd1;
            else if (state == S_RESP) begin
                burst_counter <= '0;
                mispred_flag <= '0;
            end
        end
    end

    always_comb begin
        dummy      = bmem_raddr;

        dfp_rdata  = 'x;
        dfp_resp   = '0;

        bmem_addr  = 'x;
        bmem_read  = '0;
        bmem_write = '0;
        bmem_wdata = 'x;

        state_next = state;

        case (state) 
            S_A_IDLE: begin
                if (!br_mispred && dfp_read) begin
                    state_next = S_RBURST;
                    bmem_read  = '1;
                    bmem_addr  = dfp_addr;
                end else if (!br_mispred && dfp_write) begin
                    state_next = S_WBURST;
                    bmem_addr  = dfp_addr;
                end
            end

            S_RBURST: begin
                if (bmem_ready && bmem_rvalid && burst_counter == 2'd3) state_next = S_RESP;
            end

            S_WBURST: begin
                if (bmem_ready && burst_counter == 2'd3) state_next = S_RESP;
                bmem_write = '1;
                bmem_addr  = dfp_addr_reg;
                bmem_wdata = dfp_wdata_reg[burst_counter*64 +: 64];
            end

            S_RESP: begin
                dfp_rdata  = rbuffer;
                if (mispred_flag) dfp_resp   = '0;
                else dfp_resp   = '1;
                state_next = S_A_IDLE;
            end
        endcase
    end
endmodule : cacheline_adapter