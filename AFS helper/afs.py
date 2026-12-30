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

from afs_file import AfsFile, MAX_FILENAME_LENGTH, MAX_FILE_SIZE
from afs_disk import AfsDisk
from afs_file_entry import AfsFileEntry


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
        raise Exception("No such directory")


    def findEmptyFileEntry(self):
        sector = FIRST_TABLE_SECTOR # counts sectors
        while sector < LAST_TABLE_SECTOR:
            file_table = self.disk.readSector(sector)
            index = 0       # counts file entries within a sector
            while index < SECTOR_SIZE / FILE_ENTRY_SIZE:
                file_exists = file_table.sector_bytes[index * FILE_ENTRY_SIZE] != 0
                if not file_exists:
                    return AfsFileEntry(sector, index)
                index += 1
            sector += 1
        raise Exception('Disk full')


    def findFile(self, filename):
        sector_number = FIRST_TABLE_SECTOR # counts sectors
        while sector_number < LAST_TABLE_SECTOR:
            file_table = self.disk.readSector(sector_number)
            index = 0       # counts file entries within a sector
            while index < SECTOR_SIZE / FILE_ENTRY_SIZE:
                offset = index * FILE_ENTRY_SIZE
                text = file_table.sector_bytes[offset:offset + MAX_FILENAME_LENGTH].split(b'\x00', 1)[0].decode('ascii')
                if text == filename: # file found
                    file_entry_bytes = file_table.sector_bytes[offset:offset + FILE_ENTRY_SIZE]
                    file_entry = AfsFileEntry(file_entry_bytes, sector_number, index)
                    return AfsFile(self.disk, file_entry)
                index += 1
            sector_number += 1
        raise Exception('File not found')


    def ls(self, dir='/'):
        dir_number = self.findFolder(dir)
        if dir_number == 0: self.listDirs()
        sector_number = FIRST_TABLE_SECTOR # counts sectors
        while sector_number < LAST_TABLE_SECTOR:
            file_table = self.disk.readSector(sector_number)
            index = 0       # counts file entries within a sector
            while index < SECTOR_SIZE / FILE_ENTRY_SIZE:
                offset = index * FILE_ENTRY_SIZE
                text = file_table.sector_bytes[offset:offset + MAX_FILENAME_LENGTH].split(b'\x00', 1)[0].decode('ascii')
                if len(text) > 0: # file found
                    file_entry_bytes = file_table.sector_bytes[offset:offset + FILE_ENTRY_SIZE]
                    file_entry = AfsFileEntry(file_entry_bytes, sector_number, index)
                    file = AfsFile(self.disk, file_entry)
                    if file.dir == dir_number:
                        file.list_file()
                index += 1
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


    def saveFile(self, filename, dir_name):
        if os.path.getsize(filename) > MAX_FILE_SIZE:
            print('file exceeds 16KB')
            sys.exit
        dir = self.findFolder(dir_name)
        file_entry = self.findEmptyFileEntry()


    def format(self):
        fsname = 'AFS 1.0'
        sector_bytes = bytearray(fsname.encode())
        for i in range(256 - len(fsname)):
            sector_bytes.append(0)
        self.disk.writeSector(0, sector_bytes)

        sector_bytes = bytearray([])
        for i in range(256):
            sector_bytes.append(0)
        for sector in range(LAST_TABLE_SECTOR - 1):
            self.disk.writeSector(sector + 1, sector_bytes)

    def run(self):
        parser = argparse.ArgumentParser()
        parser.add_argument(
            "command",
            choices=["cat", "dump", "ls", "format"],
            help="Operation to perform"
        )
        parser.add_argument('--sector', '-s', type=int, default=-1, help='sector number')
        parser.add_argument('--file', '-f', type=str, help='file to store to disk')
        parser.add_argument('--dir', '-d', type=str, default='/', help="directory name")
        args = parser.parse_args()

        sector = args.sector
        filename = args.file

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
            if args.command == 'format':
                self.format()
                sys.exit()
        finally:
            self.disk.unmount()




writer = AfsFilesystem()
writer.run()