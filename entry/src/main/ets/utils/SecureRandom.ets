import { cryptoFramework } from '@kit.CryptoArchitectureKit';

export function secureRandomNumber(): number {
  const rand = cryptoFramework.createRandom();
  const randData = rand.generateRandomSync(8);
  const bytes = randData.data;
  let v = BigInt(0);
  for (let i = 0; i < 8; i++) {
    v = (v << BigInt(8)) | BigInt(bytes[i]);
  }
  return Number(v >> BigInt(11)) / Number(BigInt(1) << BigInt(53));
}

export function secureRandomId(): string {
  const a = Math.floor(secureRandomNumber() * 0xffffffff).toString(16).padStart(8, '0');
  const b = Math.floor(secureRandomNumber() * 0xffffffff).toString(16).padStart(8, '0');
  return `${a}${b}`;
}
