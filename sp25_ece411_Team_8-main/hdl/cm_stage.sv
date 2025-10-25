module cm_stage
import types::*;
(
    input  rob_reg_t    rob_reg,
    output logic        br_mispred,
    output logic [31:0] br_dest,
    output logic [63:0] br_order,
    output logic        commit_out,
    output logic [6:0]  rd_paddr,
    output logic [4:0]  rd_addr,

    output logic [6:0]  rrat_rd_paddr,

    // output logic [4:0]  rs1_addr, rs2_addr,
    // input  logic        rs1_rdy, rs2_rdy,

    // for memops
    // rob
    output logic        mem_stall,

    // prf read
    input  logic [31:0] rs1_v, rs2_v,
    // output logic [5:0]  rs1_s, rs2_s,

    // cache
    output logic [31:0] dmem_addr, dmem_wdata,
    output logic [3:0]  dmem_wmask,

    input  logic        dmem_resp,

    output rvfi_mon_t   rvfi_cm_reg,
    output logic        free_rf,

    //for gshare
    output logic        br_wen,   
    output logic        br_result,
    output logic  [5:0] pht_write,
    output logic  [1:0] br_ctr_in,
  
    // load iss
    output logic        cm_store,

    input  logic [31:0] dmem_addr_full
);
    
    // logic [31:0] dmem_addr_full, dmem_wdata_reg;
    logic [31:0] dmem_wdata_reg;
    logic [3:0]  dmem_wmask_reg;

    // logic [31:0] rs1_v_reg, rs2_v_reg;
    // logic        dmem_resp_reg;
    // logic   [6:0]   opcode_reg;

    logic   [2:0]   funct3;
    logic   [6:0]   funct7;
    logic   [6:0]   opcode;
    // logic   [31:0]  s_imm;
    logic   [31:0]  b_imm;

    assign funct3 = rob_reg.inst[14:12];
    assign funct7 = rob_reg.inst[31:25];
    assign opcode = rob_reg.inst[6:0];
    // assign s_imm  = {{20{rob_reg.inst[31]}}, rob_reg.inst[31:25], rob_reg.inst[11:7]};
    assign b_imm  = {{19{rob_reg.inst[31]}}, rob_reg.inst[31], rob_reg.inst[7], rob_reg.inst[30:25], rob_reg.inst[11:8], 1'b0};
    assign dmem_addr = {dmem_addr_full[31:2], 2'd0};
    assign dmem_wdata = dmem_wdata_reg;
    assign dmem_wmask = dmem_wmask_reg;
    // assign dmem_addr_full = unsigned'(rs1_v) + s_imm;

    always_comb begin
        commit_out = '0;
        rd_paddr = '0;
        rd_addr = '0;
        rvfi_cm_reg = '0;
        br_dest = '0;
        br_mispred = '0;
        br_result  = '0;
        br_order = '0;
        br_wen = '0;
        pht_write = '0;
        br_ctr_in = '0;
        mem_stall = '0;
        // rs1_s = '0;
        // rs2_s = '0;
        // dmem_addr_full = '0;
        dmem_wdata_reg = '0;
        dmem_wmask_reg = '0;

        // rs1_addr = '0;
        // rs2_addr = '0;
        free_rf ='0;

        rrat_rd_paddr = '0;
        cm_store = '0;

        if(rob_reg.done) begin
            if (opcode == op_b_store) begin
                commit_out = '0;
                mem_stall = '1;

                // rs1_addr = rob_reg.inst[19:15];
                // rs2_addr = rob_reg.inst[24:20];

                // if (rs1_rdy) rs1_s = {1'd0, rob_reg.inst[19:15]};
                // else rs1_s = rob_reg.rs1_paddr;

                // if (rs2_rdy) rs2_s = {1'd0, rob_reg.inst[24:20]};
                // else rs2_s = rob_reg.rs2_paddr;

                rvfi_cm_reg.order    = rob_reg.rvfi_reg.order;
                rvfi_cm_reg.inst     = rob_reg.rvfi_reg.inst;
                rvfi_cm_reg.pc_rdata = rob_reg.rvfi_reg.pc_rdata;
                rvfi_cm_reg.rs1_addr = rob_reg.inst[19:15];

                if((opcode == op_b_br) && rob_reg.br_result)begin 
                    rvfi_cm_reg.pc_wdata = rob_reg.rvfi_reg.pc_rdata + b_imm; end
                else begin rvfi_cm_reg.pc_wdata = rob_reg.rvfi_reg.pc_wdata;  end
                
                // dmem_addr_full = unsigned'(rs1_v) + s_imm;

                unique case (funct3)
                    store_f3_sb : begin
                        dmem_wmask_reg = 4'b0001 << dmem_addr_full[1:0];
                        dmem_wdata_reg[8 *dmem_addr_full[1:0] +: 8 ] = rs2_v[7 :0];
                    end
                    store_f3_sh : begin
                        dmem_wmask_reg = 4'b0011 << dmem_addr_full[1:0];
                        dmem_wdata_reg[16*dmem_addr_full[1]   +: 16] = rs2_v[15:0];
                    end
                    store_f3_sw : begin
                        dmem_wmask_reg = 4'b1111;
                        dmem_wdata_reg = rs2_v;
                    end
                    default     : begin
                        dmem_wmask_reg = '0;
                        dmem_wdata_reg = '0;
                    end
                endcase

                rvfi_cm_reg.mem_addr   = {dmem_addr_full[31:2], 2'd0};
                rvfi_cm_reg.mem_wmask = dmem_wmask_reg;
                rvfi_cm_reg.rs1_rdata = rs1_v;
                rvfi_cm_reg.rs2_addr = rob_reg.inst[24:20];
                rvfi_cm_reg.rs2_rdata = rs2_v;

                if (dmem_resp) begin
                    mem_stall = 1'b0;
                    commit_out = 1'b1;
                    rd_addr = rob_reg.rd_addr;
                    cm_store = '1;
                    rvfi_cm_reg.valid     = rob_reg.done;
                    rvfi_cm_reg.mem_wdata = dmem_wdata_reg;
                end
            end
            else begin
                commit_out = '1;
                rd_paddr = rob_reg.rd_paddr;
                rrat_rd_paddr = rob_reg.rd_paddr;
                rd_addr = rob_reg.rd_addr;
                br_mispred = rob_reg.br_mispred;
                br_result  = rob_reg.br_result;
                br_dest = rob_reg.br_dest;
                br_order = rob_reg.order;
                pht_write = rob_reg.pht_index_out;
                br_ctr_in = rob_reg.pht_ctr_out;
                // for monitering
                rvfi_cm_reg = rob_reg.rvfi_reg;
                if((opcode == op_b_br) && rob_reg.br_result)begin 
                    rvfi_cm_reg.pc_wdata = rob_reg.rvfi_reg.pc_rdata + b_imm; end
                else begin rvfi_cm_reg.pc_wdata = rob_reg.rvfi_reg.pc_wdata;  end
                rvfi_cm_reg.order = rob_reg.order;

                //Testing
                rvfi_cm_reg.br_mispred = (rob_reg.inst[6:0]== op_b_br) ? rob_reg.br_mispred : '0;
                rvfi_cm_reg.is_branch  = (rob_reg.inst[6:0]== op_b_br)? '1:'0;
                //////////////////////////////////////////////////////

                mem_stall = '0;
              
                if (opcode  == op_b_br) br_wen  = '1;
                if (rob_reg.rd_addr != '0) free_rf = '1;
            end
        end
    end
endmodule