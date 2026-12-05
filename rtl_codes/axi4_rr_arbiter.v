`timescale 1ns/1ps
module axi4_rr_arbiter (
    input  wire clk,
    input  wire resetn,
    input  wire [2:0] req,
    input  wire grant_done,
    output wire [2:0] grant
    );

    reg [1:0] priority_ptr;
    reg busy;
    reg [2:0] grant_reg;

    reg [2:0] grant_next;

    // Select the next requester according to round-robin priority.
    always @(*) begin

        grant_next = 3'b000;

        case(priority_ptr)

            2'd0: begin
                if (req[0])
                    grant_next = 3'b001;
                else if (req[1])
                    grant_next = 3'b010;
                else if (req[2])
                    grant_next = 3'b100;
            end

            2'd1: begin
                if (req[1])
                    grant_next = 3'b010;
                else if (req[2])
                    grant_next = 3'b100;
                else if (req[0])
                    grant_next = 3'b001;
            end

            2'd2: begin
                if (req[2])
                    grant_next = 3'b100;
                else if (req[0])
                    grant_next = 3'b001;
                else if (req[1])
                    grant_next = 3'b010;
            end

            default: begin
                grant_next = 3'b000;
            end

        endcase

    end

    // Grant is asserted only while a requester owns the resource.
    assign grant = busy ? grant_reg : 3'b000;

    // Registered arbitration and round-robin priority update.
    always @(posedge clk or negedge resetn) begin

        if (!resetn) begin

            priority_ptr <= 2'd0;
            busy         <= 1'b0;
            grant_reg    <= 3'b000;

        end
        else begin

            if (busy) begin

                // Keep the grant stable until acceptance.
                if (grant_done) begin

                    case (grant_reg)

                        3'b001: priority_ptr <= 2'd1;
                        3'b010: priority_ptr <= 2'd2;
                        3'b100: priority_ptr <= 2'd0;

                        default: priority_ptr <= 2'd0;

                    endcase

                    busy      <= 1'b0;
                    grant_reg <= 3'b000;

                end

            end
            else begin

                // Capture a new grant when a request is present.
                if (|req) begin

                    grant_reg <= grant_next;
                    busy      <= 1'b1;

                end
                else begin

                    grant_reg <= 3'b000;
                    busy      <= 1'b0;

                end

            end

        end

    end

endmodule
