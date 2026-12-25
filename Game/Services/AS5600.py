import random
import time

from UdpInputTransport import UdpInputTransport

ADDRESS = 0x36
STATUS = 0x0B
RAW_ANGLE = 0x0C  # two bytes, high byte first

# Bits of STATUS
MAGNET_DETECTED = 1 << 5
MAGNET_TOO_WEAK = 1 << 4
MAGNET_TOO_STRONG = 1 << 3

COUNTS_PER_TURN = 4096
SLACK = 3  # counts the angle may wobble (0.26 degrees) before the knob counts as turned
POLL_SECONDS = 0.005
RETRY_SECONDS = 1  # while there is no sensor
MAX_GAP_SECONDS = 0.1  # any longer without a reading, and the knob could be more than half a turn on


def open_bus():
    from smbus import SMBus  # only there on the Raspberry Pi
    return SMBus(1)


class AS5600Sensor:
    """Sends how far the knob has turned since the service started, clockwise positive.

    Every message holds the whole total, so the game misses nothing if one gets lost.
    """

    def __init__(self, transport: UdpInputTransport, reverse=False, open_bus=open_bus):
        self.transport = transport
        self.direction = -1 if reverse else 1
        self.open_bus = open_bus
        self.bus = None
        self.run_id = random.getrandbits(32)  # tells the game when the total has started over
        self.total = 0
        self.angle = None  # where the knob counts as being, never more than SLACK off
        self.read_at = None
        self.reported = None
        self.reported_at = None

    def run(self):
        while True:
            time.sleep(self.poll(time.monotonic()))

    def poll(self, now):
        """Read the sensor once. Returns how many seconds to wait before the next time."""
        try:
            if self.bus is None:
                self.bus = self.open_bus()
            status = self.bus.read_byte_data(ADDRESS, STATUS)
            high, low = self.bus.read_i2c_block_data(ADDRESS, RAW_ANGLE, 2)
        except (OSError, ImportError) as error:
            if not self._lost_track(now):
                return POLL_SECONDS  # one bad reading, not an unplugged sensor
            self._report(f"not found ({error}). The KY-040 still works. Checking again every second", now)
            return RETRY_SECONDS

        if not status & MAGNET_DETECTED:
            self._report("no magnet in front of the sensor", now)
            return POLL_SECONDS
        if status & MAGNET_TOO_WEAK:
            self._report("reading the crank, but the magnet is too far away or off centre", now)
        elif status & MAGNET_TOO_STRONG:
            self._report("reading the crank, but the magnet is too close", now)
        else:
            self._report("reading the crank", now)

        self._turn_to((high << 8 | low) % COUNTS_PER_TURN, now)
        self.transport.send(f"AS5600 {self.run_id} {self.direction * self.total}")
        return POLL_SECONDS

    def _turn_to(self, angle, now):
        if self._lost_track(now):
            self.angle = angle
        self.read_at = now

        # The short way round: from 4095 to 0 is one step, not a whole turn back
        half = COUNTS_PER_TURN // 2
        off = (angle - self.angle + half) % COUNTS_PER_TURN - half
        moved = off - max(-SLACK, min(SLACK, off))
        self.angle += moved
        self.total += moved

    def _lost_track(self, now):
        return self.read_at is None or now - self.read_at > MAX_GAP_SECONDS

    def _report(self, message, now):
        # At most once a second, because a badly placed magnet can come and go while turning
        if message != self.reported and (self.reported_at is None or now - self.reported_at >= 1):
            print("AS5600: " + message)
            self.reported, self.reported_at = message, now
