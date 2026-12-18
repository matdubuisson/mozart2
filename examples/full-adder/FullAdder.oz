functor
import
    OS
    System
    Browser
define
    % Merge two bits stream into a new one using an operation
    % applied on the bits of both streams
    fun {MakeBinaryLogicGate Operation}
        fun {$ Bits0 Bits1}
            fun {Aux Bits0 Bits1}
                case Bits0#Bits1 of (Bit0|NextBits0)#(Bit1|NextBits1) then
                    {Operation Bit0 Bit1}|{Aux NextBits0 NextBits1}
                end
            end
        in
            thread {Aux Bits0 Bits1} end
        end
    end

    % Generates the gate builders according to the specified operations
    AndGate = {MakeBinaryLogicGate fun {$ B0 B1} B0*B1 end}
    OrGate = {MakeBinaryLogicGate fun {$ B0 B1} B0+B1-B0*B1 end}
    XorGate = {MakeBinaryLogicGate fun {$ B0 B1} (B0+B1) mod 2 end}

    fun {MakeRandomBinaryStream}
        fun {Aux}
            {Time.delay 1000}
            if {OS.rand $} mod 2 == 0 then 0|{Aux}
            else 1|{Aux} end
        end
    in
        thread {Aux} end
    end

    % Compose the full-adder for easily spawning 7 gate agents
    proc {FullAdderGate A B Cin ?S ?Cout}
        S = {XorGate A {XorGate B Cin}}
        local
            X = {AndGate B Cin}
            Y = {AndGate B A}
            Z = {AndGate Cin A}
        in
            Cout = {OrGate X {OrGate Y Z}}
        end
    end

    S0 S1 S2 C S
in
    {Browser.browse s0(S0)}
    {Browser.browse s1(S1)}
    {Browser.browse s2(S2)}
    {Browser.browse c(C)}
    {Browser.browse s(S)}
        
    S0 = {MakeRandomBinaryStream}
    S1 = {MakeRandomBinaryStream}
    S2 = {MakeRandomBinaryStream}
    {FullAdderGate S0 S1 S2 C S}
end