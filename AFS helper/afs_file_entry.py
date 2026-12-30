from constants import SECTOR_SIZE, FILE_ENTRY_SIZE, LAST_TABLE_SECTOR, MAX_FILENAME_LENGTH
from afs_file import MAX_FILE_SIZE


SIZE_LOW_BYTE = 14
SIZE_HIGH_BYTE = 15
DIR_BYTE = 13


class AfsFileEntry():

    def __init__(self, file_entry_bytes, sector=0, index=0):
        self.file_entry_bytes = file_entry_bytes
        self.sector = sector
        self.index = index


    def get_filename(self):
        return self.file_entry_bytes[0:MAX_FILENAME_LENGTH].split(b'\x00', 1)[0].decode('ascii')

    def get_size_in_bytes(self):
        return self.file_entry_bytes[SIZE_LOW_BYTE] + self.file_entry_bytes[SIZE_HIGH_BYTE] * 256

    def get_dir_number(self):
        return self.file_entry_bytes[DIR_BYTE]

    def getContentStartingSector(self):
        s = self.sector - 1
        s *= SECTOR_SIZE / FILE_ENTRY_SIZE
        s += self.index
        s *= MAX_FILE_SIZE / SECTOR_SIZE
        s += LAST_TABLE_SECTOR
        return s