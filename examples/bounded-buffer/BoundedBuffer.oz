functor
import
  OS
  System
  Browser
define
  proc {RandomDelay}
    R = 500 + {OS.rand $} mod 500
  in
    {Time.delay R}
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
    fun {GetEnd N Inputs}
      if N == 0 then Inputs
      else {GetEnd (N - 1) Inputs.2} end
    end

    fun lazy {Loop Inputs EndInputs}
      {RandomDelay}
      case Inputs of Input|NextInputs then
        Input|{Loop NextInputs thread EndInputs.2 end}
      end
    end
  in
    local EndInputs in
      thread EndInputs = {GetEnd Size Inputs} end
      {Loop Inputs EndInputs}
    end
  end

  RawProducts = {Producer 0}
  Buffer = {BoundedBuffer 4 RawProducts}
  Products = {Consumer Buffer}

  proc {Main Products}
    case Products of packet(I)|NextProducts then
      {System.show use(I + 1)}
      {Main NextProducts}
    end
  end
in
  {Browser.browse RawProducts}
  {Browser.browse Buffer}
  {Browser.browse Products}
  {Main Products}
end