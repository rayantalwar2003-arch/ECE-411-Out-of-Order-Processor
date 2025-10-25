module queue
#(
    parameter WIDTH = 32,
    parameter DEPTH = 8,
    localparam PTR_WIDTH = $clog2(DEPTH),
    localparam [WIDTH - 1:0] MAX_INDEX = DEPTH-1
)
(
    input   logic                   clk,
    input   logic                   rst,

    input   logic                   enqueue,
    input   logic                   dequeue,

    input   logic [WIDTH-1:0]       inp_data,     
    output  logic [WIDTH-1:0]       out_data,

    output  logic                   full,
    output  logic                   empty
);

    logic [WIDTH-1:0] queue [DEPTH];   
    logic [PTR_WIDTH:0] head, tail;                

    assign full  = (head[PTR_WIDTH] != tail[PTR_WIDTH]) && (head[PTR_WIDTH-1:0] == tail[PTR_WIDTH-1:0]); 
    assign empty = (head[PTR_WIDTH] == tail[PTR_WIDTH]) && (head[PTR_WIDTH-1:0] == tail[PTR_WIDTH-1:0]); 

    always_ff @(posedge clk) begin
        if (rst) begin
            for (integer i = 0; i < DEPTH; i++) begin
                queue[i] <= '0;
            end
            head  <= '0;
            tail  <= '0;
            out_data <= '0;

        end else begin
            // enqueue logic: add an element, increment tail and count
            if (enqueue && !dequeue && !full) begin
                queue[tail[PTR_WIDTH-1:0]] <= inp_data;
                tail <= tail + 1'b1;
                out_data <= '0;
            end

            // dequeue logic: remove an element, increment head and count
            else if (!enqueue && dequeue && !empty) begin
                out_data <= queue[head[PTR_WIDTH-1:0]];
                head <= head + 1'b1;
            end

            //enqueue and dequeue logic: first remove tail element, then add in the new element
            else if (enqueue && dequeue && !empty && !full) begin
                queue[tail[PTR_WIDTH-1:0]] <= inp_data;
                out_data <= queue[head[PTR_WIDTH-1:0]];
                tail <= tail + 1'b1;
                head <= head + 1'b1;
            end

            else if (enqueue && dequeue && empty) out_data <= inp_data;

            else if (enqueue && dequeue && full) begin
                queue[tail[PTR_WIDTH-1:0]] <= inp_data;
                out_data <= queue[head[PTR_WIDTH-1:0]];
                tail <= tail + 1'b1;
                head <= head + 1'b1;
            end

            else out_data <= '0;
        end
    end
endmodule : queue