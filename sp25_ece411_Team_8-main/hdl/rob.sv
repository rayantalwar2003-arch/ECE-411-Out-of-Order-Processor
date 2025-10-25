module rob
import types::*;
#(
    parameter WIDTH = 32,
    parameter DEPTH = 32,
    localparam PTR_WIDTH = $clog2(DEPTH),
    localparam [WIDTH - 1:0] MAX_INDEX = DEPTH-1
)
(

    //With CPU
    input  logic               clk,
    input  logic               rst,
    output logic               full,
    input  logic               br_mispred,

    //With RAT+ARF
    input rd_iss_ex_t          instr_reg_in,
    input logic                enqueue,

    //With Dispatch
    output logic [PTR_WIDTH:0]       rob_tail,

    //With WB (5 Ports)
    input cdb_reg_t                  cdb_reg_alu_br,
    input cdb_reg_t                  cdb_reg_alu_br_2,
    input cdb_reg_t                  cdb_reg_mul_div,
    input cdb_reg_t                  cdb_reg_mem,

    //With Commit
    output rob_reg_t                 rob_reg_out,
    output logic [PTR_WIDTH:0]       rob_head,

    input  logic mem_stall,

    output logic [4:0]  rs1_addr, rs2_addr,
    input  logic        rs1_rdy, rs2_rdy,
    output logic [6:0]  rs1_s, rs2_s,
    input  logic [31:0] rs1_v, rs2_v,
    output logic [31:0] rs1_v_reg, rs2_v_reg,
    output logic [31:0] dmem_addr_full
); 

rob_reg_t      queue      [DEPTH];
logic empty;

assign full  = (rob_head[PTR_WIDTH] != rob_tail[PTR_WIDTH]) && (rob_head[PTR_WIDTH-1:0] == rob_tail[PTR_WIDTH-1:0]); 
assign empty = (rob_head[PTR_WIDTH] == rob_tail[PTR_WIDTH]) && (rob_head[PTR_WIDTH-1:0] == rob_tail[PTR_WIDTH-1:0]);
// assign commit = queue[rob_head[PTR_WIDTH-1:0]].done;

assign rs1_addr       = queue[rob_head[PTR_WIDTH-1:0]].inst[19:15];
assign rs2_addr       = queue[rob_head[PTR_WIDTH-1:0]].inst[24:20];
assign rs1_s          = queue[rob_head[PTR_WIDTH-1:0]].inst[6:0] == op_b_store ? (rs1_rdy ? {1'd0, queue[rob_head[PTR_WIDTH-1:0]].inst[19:15]} : queue[rob_head[PTR_WIDTH-1:0]].rs1_paddr) : '0;
assign rs2_s          = queue[rob_head[PTR_WIDTH-1:0]].inst[6:0] == op_b_store ? (rs2_rdy ? {1'd0, queue[rob_head[PTR_WIDTH-1:0]].inst[24:20]} : queue[rob_head[PTR_WIDTH-1:0]].rs2_paddr) : '0;
// assign dmem_addr_full = queue[rob_head[PTR_WIDTH-1:0]].inst[6:0] == op_b_store ? unsigned'(rs1_v) + {{20{queue[rob_head[PTR_WIDTH-1:0]].inst[31]}}, queue[rob_head[PTR_WIDTH-1:0]].inst[31:25], queue[rob_head[PTR_WIDTH-1:0]].inst[11:7]} : '0;

always_ff @(posedge clk) begin
    if (rst || br_mispred) begin
        for (integer i = 0; i < DEPTH; i++) begin
            queue[i]    <= '0;
        end
        rob_head    <= '0;
        rob_tail    <= '0;
        rob_reg_out <= '0;
        // mem_stall_prev <= '0;
        rs1_v_reg <= '0;
        rs2_v_reg <= '0;
        dmem_addr_full <= '0;
    end else begin
        // mem_stall_prev <= mem_stall;
        if (!mem_stall) begin
            rs1_v_reg <= rs1_v;
            rs2_v_reg <= rs2_v;
            dmem_addr_full <= unsigned'(rs1_v) + {{20{queue[rob_head[PTR_WIDTH-1:0]].inst[31]}}, queue[rob_head[PTR_WIDTH-1:0]].inst[31:25], queue[rob_head[PTR_WIDTH-1:0]].inst[11:7]};
        end

        // Enqueue from RAT+ARF
        if (enqueue && !queue[rob_head[PTR_WIDTH-1:0]].done && !full && !mem_stall) begin
            queue[rob_tail[PTR_WIDTH-1:0]].inst     <= instr_reg_in.inst;
            queue[rob_tail[PTR_WIDTH-1:0]].rd_paddr <= instr_reg_in.rd_paddr;
            queue[rob_tail[PTR_WIDTH-1:0]].rd_addr  <= (instr_reg_in.regf_we)? instr_reg_in.inst[11:7]: '0;
            queue[rob_tail[PTR_WIDTH-1:0]].order    <= instr_reg_in.order;
            queue[rob_tail[PTR_WIDTH-1:0]].rvfi_reg.order    <= instr_reg_in.order;
            queue[rob_tail[PTR_WIDTH-1:0]].rvfi_reg.inst     <= instr_reg_in.inst;
          
            if (instr_reg_in.inst[6:0] == op_b_store) begin
                queue[rob_tail[PTR_WIDTH-1:0]].done  <= '1;
                queue[rob_tail[PTR_WIDTH-1:0]].rvfi_reg.pc_rdata <= instr_reg_in.pc;
                queue[rob_tail[PTR_WIDTH-1:0]].rvfi_reg.pc_wdata <= instr_reg_in.pc + 32'd4;
                queue[rob_tail[PTR_WIDTH-1:0]].rs1_paddr         <= instr_reg_in.rs1_paddr;
                queue[rob_tail[PTR_WIDTH-1:0]].rs2_paddr         <= instr_reg_in.rs2_paddr;
            end
            else queue[rob_tail[PTR_WIDTH-1:0]].done <= '0;
            
            rob_tail <= rob_tail + 4'b1;
            rob_reg_out <= '0;
        end

        else if (enqueue && !queue[rob_head[PTR_WIDTH-1:0]].done && !full && mem_stall) begin
            queue[rob_tail[PTR_WIDTH-1:0]].inst     <= instr_reg_in.inst;
            queue[rob_tail[PTR_WIDTH-1:0]].rd_paddr <= instr_reg_in.rd_paddr;
            queue[rob_tail[PTR_WIDTH-1:0]].rd_addr  <= (instr_reg_in.regf_we)? instr_reg_in.inst[11:7]: '0;
            queue[rob_tail[PTR_WIDTH-1:0]].order    <= instr_reg_in.order;
            queue[rob_tail[PTR_WIDTH-1:0]].rvfi_reg.order    <= instr_reg_in.order;
            queue[rob_tail[PTR_WIDTH-1:0]].rvfi_reg.inst     <= instr_reg_in.inst;          

            if (instr_reg_in.inst[6:0] == op_b_store) begin
                queue[rob_tail[PTR_WIDTH-1:0]].done  <= '1;
                queue[rob_tail[PTR_WIDTH-1:0]].rvfi_reg.pc_rdata <= instr_reg_in.pc;
                queue[rob_tail[PTR_WIDTH-1:0]].rvfi_reg.pc_wdata <= instr_reg_in.pc + 32'd4;
                queue[rob_tail[PTR_WIDTH-1:0]].rs1_paddr         <= instr_reg_in.rs1_paddr;
                queue[rob_tail[PTR_WIDTH-1:0]].rs2_paddr         <= instr_reg_in.rs2_paddr;
            end
            else queue[rob_tail[PTR_WIDTH-1:0]].done <= '0;
            
            rob_tail <= rob_tail + 4'b1;
        end

        // Commit Logic
        else if(!enqueue && queue[rob_head[PTR_WIDTH-1:0]].done && !empty && !mem_stall) begin
            rob_reg_out <= queue[rob_head[PTR_WIDTH-1:0]];
            queue[rob_head[PTR_WIDTH-1:0]].done <= '0;
            rob_head <= rob_head + 4'b1;
        end 

        //Both Enqueue and Commit
        else if (enqueue && queue[rob_head[PTR_WIDTH-1:0]].done && !mem_stall) begin
            queue[rob_tail[PTR_WIDTH-1:0]].inst     <= instr_reg_in.inst;
            queue[rob_tail[PTR_WIDTH-1:0]].rd_paddr <= instr_reg_in.rd_paddr;
            queue[rob_tail[PTR_WIDTH-1:0]].rd_addr  <= (instr_reg_in.regf_we)? instr_reg_in.inst[11:7]: '0;
            queue[rob_tail[PTR_WIDTH-1:0]].order    <= instr_reg_in.order;
            queue[rob_tail[PTR_WIDTH-1:0]].rvfi_reg.order    <= instr_reg_in.order;
            queue[rob_tail[PTR_WIDTH-1:0]].rvfi_reg.inst     <= instr_reg_in.inst;

            if (instr_reg_in.inst[6:0] == op_b_store) begin
                queue[rob_tail[PTR_WIDTH-1:0]].done <= '1;
                queue[rob_tail[PTR_WIDTH-1:0]].rvfi_reg.pc_rdata <= instr_reg_in.pc;
                queue[rob_tail[PTR_WIDTH-1:0]].rvfi_reg.pc_wdata <= instr_reg_in.pc + 32'd4;
                queue[rob_tail[PTR_WIDTH-1:0]].rs1_paddr         <= instr_reg_in.rs1_paddr;
                queue[rob_tail[PTR_WIDTH-1:0]].rs2_paddr         <= instr_reg_in.rs2_paddr;
            end
            else queue[rob_tail[PTR_WIDTH-1:0]].done <= '0;
          
            rob_tail <= rob_tail + 4'b1;

            rob_reg_out <= queue[rob_head[PTR_WIDTH-1:0]];
            queue[rob_head[PTR_WIDTH-1:0]].done <= '0;
            rob_head <= rob_head + 4'b1;
        end 

        else if (enqueue && queue[rob_head[PTR_WIDTH-1:0]].done && !empty && mem_stall && !full) begin
            queue[rob_tail[PTR_WIDTH-1:0]].inst     <= instr_reg_in.inst;
            queue[rob_tail[PTR_WIDTH-1:0]].rd_paddr <= instr_reg_in.rd_paddr;
            queue[rob_tail[PTR_WIDTH-1:0]].rd_addr  <= (instr_reg_in.regf_we)? instr_reg_in.inst[11:7]: '0;
            queue[rob_tail[PTR_WIDTH-1:0]].order    <= instr_reg_in.order;
            queue[rob_tail[PTR_WIDTH-1:0]].rvfi_reg.order    <= instr_reg_in.order;
            queue[rob_tail[PTR_WIDTH-1:0]].rvfi_reg.inst     <= instr_reg_in.inst;
          
            if (instr_reg_in.inst[6:0] == op_b_store) begin
                queue[rob_tail[PTR_WIDTH-1:0]].done  <= '1;
                queue[rob_tail[PTR_WIDTH-1:0]].rvfi_reg.pc_rdata <= instr_reg_in.pc;
                queue[rob_tail[PTR_WIDTH-1:0]].rvfi_reg.pc_wdata <= instr_reg_in.pc + 32'd4;
                queue[rob_tail[PTR_WIDTH-1:0]].rs1_paddr         <= instr_reg_in.rs1_paddr;
                queue[rob_tail[PTR_WIDTH-1:0]].rs2_paddr         <= instr_reg_in.rs2_paddr;
            end
            else queue[rob_tail[PTR_WIDTH-1:0]].done <= '0;
            
            rob_tail <= rob_tail + 4'b1;
        end 

        else if (!mem_stall) rob_reg_out <= '0;


        //Writeback logic
        if(cdb_reg_alu_br.done) begin
            queue[cdb_reg_alu_br.rob_addr].done     <= '1;
            queue[cdb_reg_alu_br.rob_addr].rd_data  <= cdb_reg_alu_br.rd_data;
            queue[cdb_reg_alu_br.rob_addr].br_mispred <= cdb_reg_alu_br.br_mispred;
            queue[cdb_reg_alu_br.rob_addr].br_dest   <= cdb_reg_alu_br.br_dest;
            queue[cdb_reg_alu_br.rob_addr].br_result   <= cdb_reg_alu_br.br_result;
            queue[cdb_reg_alu_br.rob_addr].pht_index_out   <= cdb_reg_alu_br.pht_index_out;
            queue[cdb_reg_alu_br.rob_addr].pht_ctr_out   <= cdb_reg_alu_br.pht_ctr_out;

            // for monitering
            queue[cdb_reg_alu_br.rob_addr].rvfi_reg.valid     <= cdb_reg_alu_br.rvfi_reg.valid;
            queue[cdb_reg_alu_br.rob_addr].rvfi_reg.rs1_addr  <= cdb_reg_alu_br.rvfi_reg.rs1_addr;
            queue[cdb_reg_alu_br.rob_addr].rvfi_reg.rs2_addr  <= cdb_reg_alu_br.rvfi_reg.rs2_addr;
            queue[cdb_reg_alu_br.rob_addr].rvfi_reg.rs1_rdata <= cdb_reg_alu_br.rvfi_reg.rs1_rdata;
            queue[cdb_reg_alu_br.rob_addr].rvfi_reg.rs2_rdata <= cdb_reg_alu_br.rvfi_reg.rs2_rdata;
            queue[cdb_reg_alu_br.rob_addr].rvfi_reg.regf_we   <= cdb_reg_alu_br.rvfi_reg.regf_we;
            queue[cdb_reg_alu_br.rob_addr].rvfi_reg.rd_addr   <= cdb_reg_alu_br.rvfi_reg.rd_addr;
            queue[cdb_reg_alu_br.rob_addr].rvfi_reg.rd_wdata  <= cdb_reg_alu_br.rvfi_reg.rd_wdata;
            queue[cdb_reg_alu_br.rob_addr].rvfi_reg.pc_rdata  <= cdb_reg_alu_br.rvfi_reg.pc_rdata;
            queue[cdb_reg_alu_br.rob_addr].rvfi_reg.pc_wdata  <= cdb_reg_alu_br.rvfi_reg.pc_wdata;
            queue[cdb_reg_alu_br.rob_addr].rvfi_reg.mem_addr  <= cdb_reg_alu_br.rvfi_reg.mem_addr;
            queue[cdb_reg_alu_br.rob_addr].rvfi_reg.mem_rmask <= cdb_reg_alu_br.rvfi_reg.mem_rmask;
            queue[cdb_reg_alu_br.rob_addr].rvfi_reg.mem_rdata <= cdb_reg_alu_br.rvfi_reg.mem_rdata;
        end 

        if(cdb_reg_alu_br_2.done) begin
            queue[cdb_reg_alu_br_2.rob_addr].done     <= '1;
            queue[cdb_reg_alu_br_2.rob_addr].rd_data  <= cdb_reg_alu_br_2.rd_data;
            queue[cdb_reg_alu_br_2.rob_addr].br_mispred <= cdb_reg_alu_br_2.br_mispred;
            queue[cdb_reg_alu_br_2.rob_addr].br_dest   <= cdb_reg_alu_br_2.br_dest;
            queue[cdb_reg_alu_br_2.rob_addr].br_result   <= cdb_reg_alu_br_2.br_result;
            queue[cdb_reg_alu_br_2.rob_addr].pht_index_out   <= cdb_reg_alu_br_2.pht_index_out;
            queue[cdb_reg_alu_br_2.rob_addr].pht_ctr_out   <= cdb_reg_alu_br_2.pht_ctr_out;

            // for monitering
            queue[cdb_reg_alu_br_2.rob_addr].rvfi_reg.valid     <= cdb_reg_alu_br_2.rvfi_reg.valid;
            queue[cdb_reg_alu_br_2.rob_addr].rvfi_reg.rs1_addr  <= cdb_reg_alu_br_2.rvfi_reg.rs1_addr;
            queue[cdb_reg_alu_br_2.rob_addr].rvfi_reg.rs2_addr  <= cdb_reg_alu_br_2.rvfi_reg.rs2_addr;
            queue[cdb_reg_alu_br_2.rob_addr].rvfi_reg.rs1_rdata <= cdb_reg_alu_br_2.rvfi_reg.rs1_rdata;
            queue[cdb_reg_alu_br_2.rob_addr].rvfi_reg.rs2_rdata <= cdb_reg_alu_br_2.rvfi_reg.rs2_rdata;
            queue[cdb_reg_alu_br_2.rob_addr].rvfi_reg.regf_we   <= cdb_reg_alu_br_2.rvfi_reg.regf_we;
            queue[cdb_reg_alu_br_2.rob_addr].rvfi_reg.rd_addr   <= cdb_reg_alu_br_2.rvfi_reg.rd_addr;
            queue[cdb_reg_alu_br_2.rob_addr].rvfi_reg.rd_wdata  <= cdb_reg_alu_br_2.rvfi_reg.rd_wdata;
            queue[cdb_reg_alu_br_2.rob_addr].rvfi_reg.pc_rdata  <= cdb_reg_alu_br_2.rvfi_reg.pc_rdata;
            queue[cdb_reg_alu_br_2.rob_addr].rvfi_reg.pc_wdata  <= cdb_reg_alu_br_2.rvfi_reg.pc_wdata;
            queue[cdb_reg_alu_br_2.rob_addr].rvfi_reg.mem_addr  <= cdb_reg_alu_br_2.rvfi_reg.mem_addr;
            queue[cdb_reg_alu_br_2.rob_addr].rvfi_reg.mem_rmask <= cdb_reg_alu_br_2.rvfi_reg.mem_rmask;
            queue[cdb_reg_alu_br_2.rob_addr].rvfi_reg.mem_rdata <= cdb_reg_alu_br_2.rvfi_reg.mem_rdata;
        end 

        if(cdb_reg_mul_div.done) begin
            queue[cdb_reg_mul_div.rob_addr].done    <= '1;
            queue[cdb_reg_mul_div.rob_addr].rd_data <= cdb_reg_mul_div.rd_data;

            // for monitering
            queue[cdb_reg_mul_div.rob_addr].rvfi_reg.valid     <= cdb_reg_mul_div.rvfi_reg.valid;
            queue[cdb_reg_mul_div.rob_addr].rvfi_reg.rs1_addr  <= cdb_reg_mul_div.rvfi_reg.rs1_addr;
            queue[cdb_reg_mul_div.rob_addr].rvfi_reg.rs2_addr  <= cdb_reg_mul_div.rvfi_reg.rs2_addr;
            queue[cdb_reg_mul_div.rob_addr].rvfi_reg.rs1_rdata <= cdb_reg_mul_div.rvfi_reg.rs1_rdata;
            queue[cdb_reg_mul_div.rob_addr].rvfi_reg.rs2_rdata <= cdb_reg_mul_div.rvfi_reg.rs2_rdata;
            queue[cdb_reg_mul_div.rob_addr].rvfi_reg.regf_we   <= cdb_reg_mul_div.rvfi_reg.regf_we;
            queue[cdb_reg_mul_div.rob_addr].rvfi_reg.rd_addr   <= cdb_reg_mul_div.rvfi_reg.rd_addr;
            queue[cdb_reg_mul_div.rob_addr].rvfi_reg.rd_wdata  <= cdb_reg_mul_div.rvfi_reg.rd_wdata;
            queue[cdb_reg_mul_div.rob_addr].rvfi_reg.pc_rdata  <= cdb_reg_mul_div.rvfi_reg.pc_rdata;
            queue[cdb_reg_mul_div.rob_addr].rvfi_reg.pc_wdata  <= cdb_reg_mul_div.rvfi_reg.pc_wdata;
            queue[cdb_reg_mul_div.rob_addr].rvfi_reg.mem_addr  <= cdb_reg_mul_div.rvfi_reg.mem_addr;
            queue[cdb_reg_mul_div.rob_addr].rvfi_reg.mem_rmask <= cdb_reg_mul_div.rvfi_reg.mem_rmask;
            queue[cdb_reg_mul_div.rob_addr].rvfi_reg.mem_rdata <= cdb_reg_mul_div.rvfi_reg.mem_rdata;
        end

        if(cdb_reg_mem.done) begin
            queue[cdb_reg_mem.rob_addr].done     <= '1;
            queue[cdb_reg_mem.rob_addr].rd_data  <= cdb_reg_mem.rd_data;

            // for monitering
            queue[cdb_reg_mem.rob_addr].rvfi_reg.valid     <= cdb_reg_mem.rvfi_reg.valid;
            queue[cdb_reg_mem.rob_addr].rvfi_reg.rs1_addr  <= cdb_reg_mem.rvfi_reg.rs1_addr;
            queue[cdb_reg_mem.rob_addr].rvfi_reg.rs2_addr  <= cdb_reg_mem.rvfi_reg.rs2_addr;
            queue[cdb_reg_mem.rob_addr].rvfi_reg.rs1_rdata <= cdb_reg_mem.rvfi_reg.rs1_rdata;
            queue[cdb_reg_mem.rob_addr].rvfi_reg.rs2_rdata <= cdb_reg_mem.rvfi_reg.rs2_rdata;
            queue[cdb_reg_mem.rob_addr].rvfi_reg.regf_we   <= cdb_reg_mem.rvfi_reg.regf_we;
            queue[cdb_reg_mem.rob_addr].rvfi_reg.rd_addr   <= cdb_reg_mem.rvfi_reg.rd_addr;
            queue[cdb_reg_mem.rob_addr].rvfi_reg.rd_wdata  <= cdb_reg_mem.rvfi_reg.rd_wdata;
            queue[cdb_reg_mem.rob_addr].rvfi_reg.pc_rdata  <= cdb_reg_mem.rvfi_reg.pc_rdata;
            queue[cdb_reg_mem.rob_addr].rvfi_reg.pc_wdata  <= cdb_reg_mem.rvfi_reg.pc_wdata;
            queue[cdb_reg_mem.rob_addr].rvfi_reg.mem_addr  <= cdb_reg_mem.rvfi_reg.mem_addr;
            queue[cdb_reg_mem.rob_addr].rvfi_reg.mem_rmask <= cdb_reg_mem.rvfi_reg.mem_rmask;
            queue[cdb_reg_mem.rob_addr].rvfi_reg.mem_rdata <= cdb_reg_mem.rvfi_reg.mem_rdata;
        end
    end
end
endmodule