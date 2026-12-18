functor
import
    OS
    System
    Browser
define
    fun {GenerateIncrementalStream}
        fun lazy {Aux I}
            I|{Aux I + 1}
        end
    in
        {Aux 0}
    end

    % Lazily multiply all elements of a stream
    fun lazy {Times Stream N}
        case Stream of Elem|NextStream then
            (Elem*N)|{Times NextStream N}
        end
    end

    % Lazily merge two sorted streams into a new sorted one
    fun lazy {Merge LStream RStream}
        case LStream#RStream of (LElem|NextLStream)#(RElem|NextRStream) then
            if LElem < RElem then
                LElem|{Merge NextLStream RStream}
            elseif LElem > RElem then
                RElem|{Merge LStream NextRStream}
            else
                LElem|{Merge NextLStream NextRStream}
            end
        end
    end

    % Forces the elements to be needed
    proc {Touch S N}
        {Time.delay 1000}
        if N == 0 then skip
        else
            {Wait S}
            {Touch S.2 N - 1}
        end
    end

    S1 S2 S3 S4 S
in
    {Browser.browse s1(S1)}
    {Browser.browse s2(S2)}
    {Browser.browse s3(S3)}
    {Browser.browse s4(S4)}
    {Browser.browse S}
    S1 = {GenerateIncrementalStream}
    S2 = {Times S1 2}
    S3 = {Times S1 3}
    S4 = {Times S1 5}
    S = {Merge S2 {Merge S3 S4}}
    {Touch S 20}
end