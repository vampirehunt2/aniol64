import argparse
import os
import sys

from constants import \
    FOLDER_SECTOR, \
    MAX_FOLDERS, \
    FIRST_TABLE_SECTOR, \
    LAST_TABLE_SECTOR, \
    SECTOR_SIZE, \
    FILE_ENTRY_SIZE, \
    MAX_FOLDERNAME_LENGTH, \
    FOLDER_ENTRY_SIZE

from afs_file import AfsFile, MAX_FILENAME_LENGTH
from afs_disk import AfsDisk

    
    
#if os.path.getsize(filename) > MAX_FILE_SIZE:
#    print('file exceeds 16KB')
#    sys.exit


class AfsFilesystem():

    def __init__(self):
        self.disk = AfsDisk(1)
        
        
    def findFolder(self, folder_name):
        if folder_name == '/':
            return 0
        sector = FOLDER_SECTOR
        folder_table = self.disk.readSector(sector)
        offset = 0
        length = 8
        count = 0
        while count < MAX_FOLDERS:
            text = folder_table.sector_bytes[offset:offset + length].split(b'\x00', 1)[0].decode('ascii')
            if text == folder_name:
                return count
            count += 1
            offset += length
        raise Exception("No sch directory")


    def findEmptyFileEntry(self):
        sector = FIRST_TABLE_SECTOR # counts sectors
        count = 0  # counts overall file entries
        while sector < LAST_TABLE_SECTOR:
            file_table = self.disk.readSector(sector)
            file_entry_number = 0       # counts file entries within a sector
            while file_entry_number < SECTOR_SIZE / FILE_ENTRY_SIZE:
                file_exists = file_table.sector_bytes[file_entry_number * FILE_ENTRY_SIZE] != 0
                if not file_exists:
                    return count
                file_entry_number += 1
                count += 1
            sector += 1
        raise Exception('Disk full')


    def findFile(self, filename):
        sector_number = FIRST_TABLE_SECTOR # counts sectors
        while sector_number < LAST_TABLE_SECTOR:
            file_table = self.disk.readSector(sector_number)
            file_entry_number = 0       # counts file entries within a sector
            while file_entry_number < SECTOR_SIZE / FILE_ENTRY_SIZE:
                offset = file_entry_number * FILE_ENTRY_SIZE
                text = file_table.sector_bytes[offset:offset + MAX_FILENAME_LENGTH].split(b'\x00', 1)[0].decode('ascii')
                if text == filename: # file found
                    return AfsFile(self.disk, file_table, file_entry_number)
                file_entry_number += 1
            sector_number += 1
        raise Exception('File not found')


    def ls(self, dir='/'):
        dir_number = self.findFolder(dir)
        if dir_number == 0: self.listDirs()
        sector_number = FIRST_TABLE_SECTOR # counts sectors
        while sector_number < LAST_TABLE_SECTOR:
            file_table = self.disk.readSector(sector_number)
            file_entry_number = 0       # counts file entries within a sector
            while file_entry_number < SECTOR_SIZE / FILE_ENTRY_SIZE:
                offset = file_entry_number * FILE_ENTRY_SIZE
                text = file_table.sector_bytes[offset:offset + MAX_FILENAME_LENGTH].split(b'\x00', 1)[0].decode('ascii')
                if len(text) > 0: # file found
                    file = AfsFile(self.disk, file_table, file_entry_number)
                    if file.dir == dir_number:
                        print(file.filename)
                file_entry_number += 1
            sector_number += 1


    def listDirs(self):
        sector = FOLDER_SECTOR
        folder_table = self.disk.readSector(sector)
        offset = FOLDER_ENTRY_SIZE
        count = 0
        while count < MAX_FOLDERS:
            text = folder_table.sector_bytes[offset:offset + MAX_FOLDERNAME_LENGTH].split(b'\x00', 1)[0].decode('ascii')
            if len(text) > 0:
                print("/" + text)
            count += 1
            offset += MAX_FOLDERNAME_LENGTH


    def run(self):
        parser = argparse.ArgumentParser()
        parser.add_argument(
            "command",
            choices=["cat", "dump", "ls"],
            help="Operation to perform"
        )
        parser.add_argument('--sector', '-s', type=int, default=-1, help='sector number')
        parser.add_argument('--file', '-f', type=str, help='file to store to disk')
        parser.add_argument('--dir', '-d', type=str, default='/', help="directory name")
        args = parser.parse_args()

        sector = args.sector
        filename = args.file
        #if len(filename) > 13:
        #    print('filename too long')
        #    sys.exit

        try:
            self.disk.mount()
            if args.command == 'dump':
                self.disk.readSector(sector).printSector()
                sys.exit()
            if args.command == 'cat':
                file = self.findFile(filename)
                file_contents = file.getTextContents()
                print(file_contents.replace('\r', '\n\r'))
                sys.exit()
            if args.command == 'ls':
                self.ls(args.dir)
                sys.exit()
        finally:
            self.disk.unmount()




writer = AfsFilesystem()
writer.run()