functor
import
  OS
  System
%  Browser

  Identity at 'x-oz://boot/Identity'
define
  proc {RandomDelay} % Make the simulation visible by eye
    R = 500 + {OS.rand $} mod 500
  in
    %{Time.delay R}
    skip
  end

  fun lazy {Producer I}
    {RandomDelay}
    I|{Producer (I + 1)}
  end

  fun lazy {Consumer Stream}
    {RandomDelay}
    case Stream of Element|NextStream then
      packet(Element)|{Consumer NextStream}
    end
  end

  fun {BoundedBuffer Size Inputs}
    % Marks N first elements as needed then returns
    % the variable pointing on the N nth element
    fun {GetEnd N Inputs}
      if N == 0 then Inputs
      else {GetEnd (N - 1) Inputs.2} end
    end

    % EndInputs is Inputs N steps later
    fun lazy {Loop Inputs EndInputs}
      {RandomDelay}
      case Inputs of Input|NextInputs then
        % When I nth element is sent to consumer,
        % it requests I+N nth element to producer
        Input|{Loop NextInputs thread EndInputs.2 end}
      end
    end
  in
    local EndInputs in
      thread EndInputs = {GetEnd Size Inputs} end
      {Loop Inputs EndInputs}
    end
  end

  proc {Main Products} % Forces elements to be computed by marking them as needed
    case Products of packet(I)|NextProducts then
      {System.show use(I + 1)}
      {Main NextProducts}
    end
  end
in
  local RawProducts Buffer Products in
    {Identity.setId RawProducts 99999991}
    {Identity.setId Buffer 99999992}
    {Identity.setId Products 99999993}

    RawProducts = {Producer 0}
    Buffer = {BoundedBuffer 4 RawProducts}
    Products = {Consumer Buffer}

 %   {Browser.browse RawProducts}
 %   {Browser.browse Buffer}
 %   {Browser.browse Products}
    {Main Products}
  end
end
