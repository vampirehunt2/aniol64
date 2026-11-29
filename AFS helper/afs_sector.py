

class AfsSector():


    def __init__(self, sector_bytes):
        self.sector_bytes = sector_bytes


    def getSectorText(self):
        return self.sector_bytes.decode('utf-8', errors='ignore')
            

    def printSector(self):
        print("offs |----------------fname----------------| dir   size")
        # Dump 16 bytes per line
        for offset in range(0, len(self.sector_bytes), 16):
            chunk = self.sector_bytes[offset:offset + 16]
            hex_part = ' '.join(f'{b:02X}' for b in chunk)
            ascii_part = ''.join(
                chr(b) if 32 <= b <= 126 else '.'
                for b in chunk
            )
            print(f'{offset:04X}  {hex_part:<47}  {ascii_part}')