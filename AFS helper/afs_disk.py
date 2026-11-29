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
            win32file.GENERIC_READ,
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
        filtered = bytearray()
        for i in range(0, len(data), 4):
            filtered.extend(data[i:i+2])
        return AfsSector(filtered)


