import win32file

from afs_sector import AfsSector

class AfsDisk():

    def __init__(self, number):
        self.number = number
        self.path = r"\\.\PhysicalDrive" + str(self.number)
        self.disk_handle = None


    def mount(self):
        self.disk_handle = win32file.CreateFile(
            r"\\.\PhysicalDrive1",
            win32file.GENERIC_READ | win32file.GENERIC_WRITE,
            win32file.FILE_SHARE_READ | win32file.FILE_SHARE_WRITE,
            None,
            win32file.OPEN_EXISTING,
            0,
            None
        )


    def unmount(self):
        if self.disk_handle is not None: 
            win32file.CloseHandle(self.disk_handle)    


    def readSector(self, sector_number):
        win32file.SetFilePointer(self.disk_handle, sector_number * 512, 0)
        data = win32file.ReadFile(self.disk_handle, 512)[1]
        # Keep only the first two bytes out of every four
        condensed = bytearray()
        for i in range(0, len(data), 4):
            condensed.extend(data[i:i+2])
        return AfsSector(condensed)


    def writeSector(self, sector_number, data):
        win32file.SetFilePointer(self.disk_handle, sector_number * 512, 0)
        expanded = bytearray()
        for i in range(0, len(data), 2):
            expanded.extend(data[i:i+2])  # keep the original two bytes
            expanded.extend(b'\x00\x00')  # add two zero bytes
        win32file.WriteFile(self.disk_handle, expanded)
        win32file.FlushFileBuffers(self.disk_handle)



