import win32file
import argparse
import os

#if len(filename) > 13:
#    print('filename too long')
#    sys.exit
#    
#    
#if os.path.getsize(filename) > MAX_FILE_SIZE:
#    print('file exceeds 16KB')
#    sys.exit

FOLDER_SECTOR = 0           # sector number where directories are kept
FIRST_TABLE_SECTOR = 1
LAST_TABLE_SECTOR = 64
FILE_TABLE_SECTORS = 63     # number of sector where file entries are kept
FOLDER_ENTRY_SIZE = 8
FILE_ENTRY_SIZE = 16
MAX_FOLDERS = 31
SECTOR_SIZE = 256
MAX_FILE_SIZE = 16 * 1024

class AFSWriter():

    def __init__(self):
        self.disk = self.openDisk()

    
    def openDisk(self):
        # Read one CF sector
        disk = win32file.CreateFile(
            r"\\.\PhysicalDrive1",
            win32file.GENERIC_READ,
            win32file.FILE_SHARE_READ | win32file.FILE_SHARE_WRITE,
            None,
            win32file.OPEN_EXISTING,
            0,
            None
        )
        return disk
    
    def closeDisk(self):
        if self.disk is not None: 
            win32file.CloseHandle(self.disk)    
    
      
    def readSector(self, sector):
        win32file.SetFilePointer(self.disk, sector * 512, 0)
        data = win32file.ReadFile(self.disk, 512)[1]
        # Keep only the first two bytes out of every four
        filtered = bytearray()
        for i in range(0, len(data), 4):
            filtered.extend(data[i:i+2])
        return filtered
    
    
    def printSector(self, sector_bytes):
        print("offs |----------------fname----------------| |dir| size")
        # Dump 16 bytes per line
        for offset in range(0, len(sector_bytes), 16):
            chunk = sector_bytes[offset:offset + 16]
            hex_part = ' '.join(f'{b:02X}' for b in chunk)
            ascii_part = ''.join(
                chr(b) if 32 <= b <= 126 else '.'
                for b in chunk
            )
            print(f'{offset:04X}  {hex_part:<47}  {ascii_part}')
        
        
    def findFolder(self, folder_name):
        if folder_name == '/':
            return 0
        sector = FOLDER_SECTOR
        folder_table = self.readSector(sector)
        offset = 0
        length = 8
        count = 0
        while count < MAX_FOLDERS:
            text = folder_table[offset:offset + length].split(b'\x00', 1)[0].decode('ascii')
            if text == folder_name:
                return count
            count += 1
            offset += length
        return -1


    def findEmptyFileEntry(self):
        sector = FIRST_TABLE_SECTOR # counts sectors
        count = 0  # counts overall file entries
        while sector < LAST_TABLE_SECTOR:
            file_table = self.readSector(sector)
            file_entry_number = 0       # counts file entries within a sector
            while file_entry_number < SECTOR_SIZE / FILE_ENTRY_SIZE:
                file_exists = file_table[file_entry_number * FILE_ENTRY_SIZE] != 0
                if not file_exists:
                    return count
                file_entry_number += 1
                count += 1
            sector += 1
        return -1   # disk full
            

    # gets the file offset, in bytes, 
    # where a file with the given entry number starts
    def getDiskOffset(self, entry):
        offset = entry * MAX_FILE_SIZE
        offset += SECTOR_SIZE # leaving one sector for the folder table 
        return offset


    def run(self):
        parser = argparse.ArgumentParser()
        parser.add_argument('--sector', type=int, default=0, help='sector number')
        parser.add_argument('--file', type=str, help='file to store to disk')
        args = parser.parse_args()

        sector = args.sector
        filename = args.file

        try:
            #self.printSector(self.readSector(sector))
            print(self.getDiskOffset(self.findEmptyFileEntry()))
        finally:
            self.closeDisk()


writer = AFSWriter()
writer.run()