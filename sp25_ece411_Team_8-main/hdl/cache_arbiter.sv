module cache_arbiter(
    input  logic clk,
    input  logic rst,

    // From I-Cache
    input  logic [31:0]  dfp_addr_i,
    input  logic         dfp_read_i,
    input  logic         dfp_write_i,
    input  logic [255:0] dfp_wdata_i,
    output logic         dfp_resp_i,
    output logic [255:0] dfp_rdata_i,
 
    // From D-Cache 
    input  logic [31:0]  dfp_addr_d,
    input  logic         dfp_read_d,
    input  logic         dfp_write_d,
    input  logic [255:0] dfp_wdata_d,
    output logic         dfp_resp_d,
    output logic [255:0] dfp_rdata_d,
 
    // To cacheline_adapter
    output logic [31:0]  dfp_addr,
    output logic         dfp_read,
    output logic         dfp_write,
    output logic [255:0] dfp_wdata,
    input  logic [255:0] dfp_rdata,
    input  logic         dfp_resp,

    input  logic         mem_busy
);

    // 0 is inst, 1 is data
    logic curr_sel;

    always_ff @(posedge clk) begin
        if (rst)
            curr_sel <= '0;
        else if (!mem_busy) begin
            if (!curr_sel && (dfp_read_d || dfp_write_d)) curr_sel <= '1;
            else if (curr_sel && !(dfp_write_d)) curr_sel <= '0;
        end
    end

    always_comb begin
        case (curr_sel)
            0: begin
                dfp_addr   = dfp_addr_i;
                dfp_read   = dfp_read_i;
                dfp_write  = dfp_write_i;
                dfp_wdata  = dfp_wdata_i;

                dfp_rdata_i = dfp_rdata;
                dfp_resp_i = dfp_resp;

                dfp_rdata_d = '0;
                dfp_resp_d = 1'b0;
            end
            1: begin
                dfp_addr   = dfp_addr_d;
                dfp_read   = dfp_read_d;
                dfp_write  = dfp_write_d;
                dfp_wdata  = dfp_wdata_d;

                dfp_rdata_d = dfp_rdata;
                dfp_resp_d = dfp_resp;

                dfp_rdata_i = '0;
                dfp_resp_i = 1'b0;
            end
        endcase
    end

endmodule