"""Sends the distance to the player's face to the game, for the scouting level. Not yet run on a Pi.

    python3 VL53L0X.py

Needs: sudo pip3 install adafruit-circuitpython-vl53l0x
"""
import time

from UdpInputTransport import UdpInputTransport


def main():
    import board  # only there on the Raspberry Pi
    import busio
    import adafruit_vl53l0x

    sensor = adafruit_vl53l0x.VL53L0X(busio.I2C(board.SCL, board.SDA))
    transport = UdpInputTransport(port=5007)
    print("Sending the distance to the game")
    while True:
        millimetres = sensor.range
        if millimetres < 2000:  # further than this means nobody is there
            transport.send(f"DIST {millimetres}")
        time.sleep(0.05)


if __name__ == "__main__":
    main()
