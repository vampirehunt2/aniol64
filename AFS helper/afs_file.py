import win32file

from constants import \
    SECTOR_SIZE, \
    FILE_ENTRY_SIZE, \
    FILE_TABLE_SECTORS, \
    MAX_FILENAME_LENGTH
    
MAX_FILE_SIZE = 16 * 1024



class AfsFile():

    def __init__(self, disk, file_entry):
        self.disk = disk
        self.file_entry = file_entry   # position in the file table sector
        self.filename = self.file_entry.get_filename()
        self.size_bytes = self.file_entry.get_size_in_bytes()
        self.size_sectors = self.size_bytes / SECTOR_SIZE
        if self.size_bytes > self.size_sectors * SECTOR_SIZE:
            self.size_sectors += 1
        self.dir = file_entry.get_dir_number()


    # gets the file offset, in sectors, 
    # where a file with the given entry number starts
    def getFirstSectorNumber(self):
        first_sector_number = self.file_entry.index * MAX_FILE_SIZE // SECTOR_SIZE
        first_sector_number += 1 # leaving one sector for the folder table 
        first_sector_number += FILE_TABLE_SECTORS  # leaving space for the file table
        return first_sector_number


    # gets the offset, in bytes, of the the file table entry of the file
    # relative to the beginning of the disk
    def getTableEntryOffset(self):
        offset = self.file_entry.index * FILE_ENTRY_SIZE
        return offset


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

    def list_file(self):
        print(self.filename, '\t', self.size_bytes)
