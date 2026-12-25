import argparse
from AS5600 import AS5600Sensor
from KY040 import KY040Encoder
from UdpInputTransport import UdpInputTransport

def main():
    parser = argparse.ArgumentParser(
        description="Sends the crank and button to the game. Works with an AS5600, a KY-040 or both."
    )
    parser.add_argument("--reverse", action="store_true", help="for an AS5600 crank that works the wrong way round")
    args = parser.parse_args()

    # Keep it in a variable, or Python may clean the knob up while the AS5600 is being read
    ky040 = KY040Encoder(
        clk=17,
        dt=18,
        sw=22,
        transport=UdpInputTransport(port=5005)
    )

    print("HardwareInputService running (event-per-rotation)")
    AS5600Sensor(UdpInputTransport(port=5006), reverse=args.reverse).run()


if __name__ == "__main__":
    main()
