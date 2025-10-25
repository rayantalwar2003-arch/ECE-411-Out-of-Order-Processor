module mul_ex_stage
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
    input  logic [65:0] mul_result,
    output logic [32:0] op_a_reg, op_b_reg,
    output logic        mul_en, mul_tc, 

    // prf
    input  logic [31:0] rs1_v, rs2_v,

    output logic [6:0]  rs1_s, rs2_s,

    // wb
    output ex_wb_t      ex_wb
);
    logic   [31:0]  a;
    logic   [31:0]  b;
    logic           en;
    logic   [32:0]  op_a, op_b;
    logic   [3:0]   counter;
    ex_wb_t         ex_wb_temp;

    logic    [32:0] as;
    logic    [32:0] bs;
    logic    [32:0] au;
    logic    [32:0] bu;

    assign as =   {a[31], a};
    assign bs =   {b[31], b};
    assign au =   {1'b0, a};
    assign bu =   {1'b0, b};
    assign mul_en = en;

    logic [2:0]  funct3;
    logic [6:0]  funct7;
    logic [4:0]  rd_addr;

    assign funct3      = iss_ex.inst[14:12];
    assign funct7      = iss_ex.inst[31:25];
    assign rd_addr     = iss_ex.inst[11:7];

    assign busy = (counter != 4'd5 && counter != '0 || iss_ex.valid);

    always_comb begin
        ex_wb  = '0;
        rs1_s  = '0;
        rs2_s  = '0;

        a = '0;
        b = '0;

        op_a = '0;
        op_b = '0;
        // mul_en = (counter!= 4'd0)? '1:'0;
        mul_tc = '0;

        if(counter == 4'd5) begin
            unique case(ex_wb_temp.inst[14:12])
                3'b000: begin ex_wb.rd_data = mul_result[31:0];  ex_wb.valid = '1;  end
                3'b001: begin ex_wb.rd_data = mul_result[63:32]; ex_wb.valid = '1;  end
                3'b010: begin ex_wb.rd_data = mul_result[63:32];  ex_wb.valid = '1;  end
                3'b011: begin ex_wb.rd_data = mul_result[63:32]; ex_wb.valid = '1;  end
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
            // busy = '1;

            rs1_s  = iss_ex.rs1_paddr;
            rs2_s  = iss_ex.rs2_paddr;

            a = rs1_v;
            b = rs2_v;
            unique case (funct3)
                3'b000: begin
                    op_a = as;
                    op_b = bs;
                    // mul_en = '1;
                    mul_tc = '1;
                end
                3'b001: begin
                    op_a = as;
                    op_b = bs;
                    // mul_en = '1;
                    mul_tc = '1;
                end
                3'b010: begin
                    op_a = as;
                    op_b = bu;
                    // mul_en = '1;
                    mul_tc = '1;
                end
                3'b011: begin
                    op_a = au;
                    op_b = bu;
                    // mul_en = '1;
                    mul_tc = '0;
                end
                default: begin
                    op_a = '0;
                    op_b = '0;
                    // mul_en = '0;
                    mul_tc = '0;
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
            op_a_reg <= op_b;
            op_b_reg <= op_a;
            en <= '1;
        end
        //Checking Progress (if met, reset everything)
        else if (counter == 4'd5) begin 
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