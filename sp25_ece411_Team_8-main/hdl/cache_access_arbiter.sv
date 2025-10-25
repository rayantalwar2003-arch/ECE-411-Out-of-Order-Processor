module cache_access_arbiter(
    input  logic clk,
    input  logic rst,

    // load
    input  logic [31:0] dmem_addr_ld,
    input  logic [3:0]  dmem_rmask_reg,
    output logic [31:0] dmem_rdata_reg,
    output logic        dmem_resp_ld,
 
    // store
    input  logic [31:0] dmem_addr_st, dmem_wdata_reg,
    input  logic [3:0]  dmem_wmask_reg,
    output logic        dmem_resp_st,
 
    // dcache
    output logic [31:0] dmem_addr, dmem_wdata,
    output logic [3:0]  dmem_rmask, dmem_wmask,
    input  logic [31:0] dmem_rdata,
    input  logic        dmem_resp
);

    // 0 is store, 1 is load
    logic curr_sel;

    always_ff @(posedge clk) begin
        if (rst) begin
            curr_sel       <= '0;
        end 
        else if (!(|dmem_wmask_reg) & !curr_sel && |dmem_rmask_reg) curr_sel <= '1;
        else if (!(|dmem_rmask_reg) &  curr_sel && |dmem_wmask_reg) curr_sel <= '0;
    end

    always_comb begin
        dmem_addr      = '0;
        dmem_wdata     = '0;
        dmem_rmask     = '0;
        dmem_wmask     = '0;
        dmem_resp_st   = '0;
        dmem_resp_ld   = '0;
        dmem_rdata_reg = '0;

        case (curr_sel)
            0: begin
                dmem_addr    = dmem_addr_st;
                dmem_wdata   = dmem_wdata_reg;
                if (|dmem_addr_st) dmem_wmask   = dmem_wmask_reg;
                dmem_resp_st = dmem_resp;
            end
            1: begin
                dmem_addr      = dmem_addr_ld;
                if (|dmem_addr_ld) dmem_rmask     = dmem_rmask_reg;
                dmem_resp_ld   = dmem_resp;
                dmem_rdata_reg = dmem_rdata;
            end
        endcase
    end
endmodule
