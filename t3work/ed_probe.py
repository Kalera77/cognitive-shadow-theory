from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PublicKey
import base64
data = b"attested-bytes"
pk = Ed25519PublicKey.from_public_bytes(b"\x01" + b"\x00" * 31)
sig = b"\x00" * 32 + b"\x00" * 32
try:
    pk.verify(sig, data)
    print("SMALL-ORDER ACCEPTED")
except Exception as e:
    print("rejected:", type(e).__name__, e)
import cryptography
print("cryptography", cryptography.__version__)
