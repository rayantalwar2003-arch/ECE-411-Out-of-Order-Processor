module div_ex_stage
import types::*;
(
    //cpu
    input               clk,
    input               rst,
    input   logic       br_mispred,
    
    // iss
    input  rd_iss_ex_t  iss_ex,
    output logic        busy,

    // IP
    input  logic [32:0] div_quo, div_remain,
    input               div_zero,
    output logic [32:0] op_a_reg, op_b_reg,
    output logic        div_en, 

    // prf
    input  logic [31:0] rs1_v, rs2_v,

    output logic [6:0]  rs1_s, rs2_s,

    // wb
    output ex_wb_t      ex_wb
);
    logic   [31:0]  a;
    logic   [31:0]  b;
    logic [32:0] op_a , op_b;
    logic   [5:0]   counter;
    ex_wb_t         ex_wb_temp;
    logic           en;

    logic    [32:0] as;
    logic    [32:0] bs;
    logic    [32:0] au;
    logic    [32:0] bu;

    assign as =   {a[31], a};
    assign bs =   {b[31], b};
    assign au =   {1'b0, a};
    assign bu =   {1'b0, b};

    logic [2:0]  funct3;
    logic [6:0]  funct7;
    logic [4:0]  rd_addr;

    assign funct3      = iss_ex.inst[14:12];
    assign funct7      = iss_ex.inst[31:25];
    assign rd_addr     = iss_ex.inst[11:7];
    assign div_en=en;

    assign busy = (counter != 6'd17 && counter != '0 || iss_ex.valid);

    logic dummy;
    assign dummy = div_zero;

    always_comb begin
        ex_wb  = '0;
        rs1_s  = '0;
        rs2_s  = '0;

        a = '0;
        b = '0;

        op_a = '0;
        op_b = '0;

        // div_en = (counter != 6'd0)? '1:'0;
        
        if(counter == 6'd17) begin
            unique case(ex_wb_temp.inst[14:12])
                3'b100: begin ex_wb.rd_data = div_quo[31:0]; ex_wb.valid = '1;  end
                3'b101: begin ex_wb.rd_data = div_quo[31:0]; ex_wb.valid = '1;  end
                3'b110: begin 
                    ex_wb.rd_data = div_remain[31:0]; 
                    ex_wb.valid = '1;  
                    end
                3'b111: begin ex_wb.rd_data = div_remain[31:0]; ex_wb.valid = '1;  end
                default: begin ex_wb.rd_data = '0; ex_wb.valid = '0; end
            endcase

            ex_wb.pc         = ex_wb_temp.pc;
            ex_wb.inst       = ex_wb_temp.inst;
            ex_wb.order      = ex_wb_temp.order;
            ex_wb.imm        = ex_wb_temp.imm;
            ex_wb.regf_we    = ex_wb_temp.regf_we;
            ex_wb.rs1_use    = ex_wb_temp.rs1_use;
            ex_wb.rs2_use    = ex_wb_temp.rs2_use;
            ex_wb.rs1_paddr  = ex_wb_temp.rs1_paddr;
            ex_wb.rs2_paddr  = ex_wb_temp.rs2_paddr;
            ex_wb.rob_addr   = ex_wb_temp.rob_addr;     
            ex_wb.rd_paddr   = ex_wb_temp.rd_paddr;
            ex_wb.rs1_rdata  = ex_wb_temp.rs1_rdata;
            ex_wb.rs2_rdata  = ex_wb_temp.rs2_rdata;
        end

        if(iss_ex.valid & ~br_mispred) begin
            rs1_s  = iss_ex.rs1_paddr;
            rs2_s  = iss_ex.rs2_paddr;

            a = rs1_v;
            b = rs2_v;
            unique case (funct3)
                3'b100: begin
                    op_a = as;
                    op_b = bs;
                    // div_en = '1;
                end
                3'b101: begin
                    op_a = au;
                    op_b = bu;
                    // div_en = '1;
                end
                3'b110: begin
                    op_a = as;
                    op_b = bs;
                    // div_en = '1;
                end
                3'b111: begin
                    op_a = au;
                    op_b = bu;
                    // div_en = '1;
                end
                default: begin
                    op_a = '0;
                    op_b = '0;
                    // div_en = '0;
                end 
            endcase
        end
    end

    always_ff @(posedge clk) begin
        if(rst|br_mispred) begin
            counter <= '0;
            ex_wb_temp <= '0;
            op_a_reg <= '0;
            op_b_reg <= '0;
            en <= '0;
        end
        //Cheking For Start
        else if (iss_ex.valid & ~br_mispred) begin
            ex_wb_temp.pc         <= iss_ex.pc;
            ex_wb_temp.inst       <= iss_ex.inst;
            ex_wb_temp.order      <= iss_ex.order;
            ex_wb_temp.imm        <= iss_ex.imm;
            ex_wb_temp.regf_we    <= iss_ex.regf_we;
            ex_wb_temp.rs1_use    <= iss_ex.rs1_use;
            ex_wb_temp.rs2_use    <= iss_ex.rs2_use;
            ex_wb_temp.rs1_paddr  <= iss_ex.rs1_paddr;
            ex_wb_temp.rs2_paddr  <= iss_ex.rs2_paddr;
            ex_wb_temp.rob_addr   <= iss_ex.rob_addr;     
            ex_wb_temp.rd_paddr   <= iss_ex.rd_paddr;
            ex_wb_temp.rs1_rdata  <= rs1_v;
            ex_wb_temp.rs2_rdata  <= rs2_v;
            counter <= counter + 1'b1;
            op_a_reg <= op_a;
            op_b_reg <= op_b;
            en <= '1;
        end
        // //Change busy one cycle earlier
        // else if (counter == 2'd1) busy <= '0;
        //Checking Progress (if met, reset everything)
        else if (counter == 6'd17) begin 
            counter <= '0; 
            ex_wb_temp <= '0;
            op_a_reg <= '0;
            op_b_reg <= '0;
            en <= '0;
        end
        //Keep Counting
        else if (busy) counter <= counter + 1'b1;

    end
endmodule