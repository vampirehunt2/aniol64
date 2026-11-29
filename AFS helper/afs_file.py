import win32file

from constants import \
    SECTOR_SIZE, \
    FILE_ENTRY_SIZE, \
    FILE_TABLE_SECTORS
    
MAX_FILENAME_LENGTH = 13 # 8.3
MAX_FILE_SIZE = 16 * 1024
SIZE_LOW_BYTE = 14
SIZE_HIGH_BYTE = 15
DIR_BYTE = 13


class AfsFile():

    def __init__(self, disk, file_table, file_entry_number):
        self.disk = disk
        self.file_table = file_table
        self.file_entry_number = file_entry_number   # position in the file table sector
        self.filename = ''
        self.size_bytes = 0
        self.size_sectors = 0
        self.dir = 0
        self.parseHeader()


    # gets the file offset, in sectors, 
    # where a file with the given entry number starts
    def getFirstSectorNumber(self):
        first_sector_number = self.file_entry_number * MAX_FILE_SIZE // SECTOR_SIZE
        first_sector_number += 1 # leaving one sector for the folder table 
        first_sector_number += FILE_TABLE_SECTORS  # leaving space for the file table
        return first_sector_number


    # gets the offset, in bytes, of the the file table entry of the file
    # relative to the beginning of the disk
    def getTableEntryOffset(self):
        offset = self.file_entry_number * FILE_ENTRY_SIZE
        return offset


    def parseHeader(self):
        offset = self.getTableEntryOffset()
        self.filename = self.file_table.sector_bytes[offset:offset + MAX_FILENAME_LENGTH].split(b'\x00', 1)[0].decode('ascii')
        self.size_bytes += self.file_table.sector_bytes[offset + SIZE_LOW_BYTE] + self.file_table.sector_bytes[offset + SIZE_HIGH_BYTE] * 256
        self.size_sectors = self.size_bytes // SECTOR_SIZE
        if self.size_bytes % SECTOR_SIZE > 0:
            self.size_sectors += 1
        self.dir = self.file_table.sector_bytes[offset + DIR_BYTE]


    def getContents(self):
        contents = []
        sector_number = self.getFirstSectorNumber()
        count = 0
        while count < self.size_sectors:
            contents.append(self.disk.readSector(sector_number))
            sector_number += 1
            count += 1
        return contents


    def getTextContents(self):
        contents = self.getContents()
        i = 0
        text = ''
        for sector in contents:
            sector_text = sector.getSectorText()
            for char in sector_text:
                if i < self.size_bytes:
                    text += char
                else:
                    return text
                i += 1

    def printContents(self):
        contents = self.getContents()
        for sector in contents:
            sector.printSector()
