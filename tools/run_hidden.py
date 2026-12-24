"""창이 필요한 프로그램(캡처·성능 측정·빌드 실행 검사)을 사용자 화면을 방해하지 않고 돌린다.

보이지 않는 별도 데스크톱에 창을 띄우므로 포커스·작업 표시줄·마우스를 건드리지 않는다.
사용법: python tools/run_hidden.py [--timeout 초] 프로그램 인자...
출력과 종료 코드는 그대로 넘긴다. 시간이 넘으면 띄운 프로그램(자식 포함)만 끝내고 124 를 돌려준다.
"""
import ctypes as C
import msvcrt
import os
import subprocess
import sys
from ctypes import wintypes as W

DESKTOP = "ParryPierceHidden"
GENERIC_ALL = 0x10000000
STARTF_USESTDHANDLES = 0x100
CREATE_SUSPENDED = 0x4
JOB_KILL_ON_CLOSE = 0x2000

k = C.WinDLL("kernel32", use_last_error=True)
u = C.WinDLL("user32", use_last_error=True)


class StartupInfo(C.Structure):
    _fields_ = [("cb", W.DWORD), ("r0", W.LPWSTR), ("desktop", W.LPWSTR), ("title", W.LPWSTR),
                ("nums", W.DWORD * 7), ("flags", W.DWORD), ("show", W.WORD), ("r1", W.WORD),
                ("r2", C.c_void_p), ("stdin", W.HANDLE), ("stdout", W.HANDLE), ("stderr", W.HANDLE)]


class ProcessInfo(C.Structure):
    _fields_ = [("process", W.HANDLE), ("thread", W.HANDLE), ("pid", W.DWORD), ("tid", W.DWORD)]


class JobLimits(C.Structure):            # JOBOBJECT_EXTENDED_LIMIT_INFORMATION
    _fields_ = [("t0", C.c_int64), ("t1", C.c_int64), ("flags", W.DWORD), ("s0", C.c_size_t), ("s1", C.c_size_t),
                ("n", W.DWORD), ("aff", C.c_size_t), ("prio", W.DWORD), ("sched", W.DWORD),
                ("io", C.c_uint64 * 6), ("mem", C.c_size_t * 4)]


u.CreateDesktopW.restype = W.HANDLE
u.CreateDesktopW.argtypes = [W.LPCWSTR, W.LPCWSTR, C.c_void_p, W.DWORD, W.DWORD, C.c_void_p]
k.CreateJobObjectW.restype = W.HANDLE
k.CreateJobObjectW.argtypes = [C.c_void_p, W.LPCWSTR]
k.SetInformationJobObject.argtypes = [W.HANDLE, C.c_int, C.c_void_p, W.DWORD]
k.AssignProcessToJobObject.argtypes = [W.HANDLE, W.HANDLE]
k.CreateProcessW.argtypes = [W.LPCWSTR, W.LPWSTR, C.c_void_p, C.c_void_p, W.BOOL, W.DWORD, C.c_void_p, W.LPCWSTR,
                             C.POINTER(StartupInfo), C.POINTER(ProcessInfo)]
k.ResumeThread.argtypes = [W.HANDLE]
k.WaitForSingleObject.argtypes = [W.HANDLE, W.DWORD]
k.GetExitCodeProcess.argtypes = [W.HANDLE, C.POINTER(W.DWORD)]
k.TerminateProcess.argtypes = [W.HANDLE, W.UINT]


def check(ok, what):
    if not ok:
        raise SystemExit("%s: %s" % (what, C.WinError(C.get_last_error())))
    return ok


def main():
    args = sys.argv[1:]
    limit = 0xFFFFFFFF
    if args[:1] == ["--timeout"]:
        limit = int(float(args[1]) * 1000)
        args = args[2:]
    if not args:
        raise SystemExit(__doc__)
    check(u.CreateDesktopW(DESKTOP, None, None, 0, GENERIC_ALL, None), "CreateDesktop")
    job = check(k.CreateJobObjectW(None, None), "CreateJobObject")
    limits = JobLimits(flags=JOB_KILL_ON_CLOSE)     # 이 실행기가 끝나면 띄운 것도 함께 끝난다
    check(k.SetInformationJobObject(job, 9, C.byref(limits), C.sizeof(limits)), "SetInformationJobObject")
    si = StartupInfo(desktop=DESKTOP, flags=STARTF_USESTDHANDLES)
    si.cb = C.sizeof(si)
    handles = []
    for f in (sys.stdin, sys.stdout, sys.stderr):
        h = msvcrt.get_osfhandle(f.fileno())
        os.set_handle_inheritable(h, True)
        handles.append(h)
    si.stdin, si.stdout, si.stderr = handles
    pi = ProcessInfo()
    line = C.create_unicode_buffer(subprocess.list2cmdline(args))
    check(k.CreateProcessW(None, line, None, None, True, CREATE_SUSPENDED, None, None, C.byref(si), C.byref(pi)), "CreateProcess")
    check(k.AssignProcessToJobObject(job, pi.process), "AssignProcessToJobObject")
    k.ResumeThread(pi.thread)
    if k.WaitForSingleObject(pi.process, limit) != 0:
        k.TerminateProcess(pi.process, 124)
        print("run_hidden: timeout", file=sys.stderr)
        return 124
    code = W.DWORD()
    k.GetExitCodeProcess(pi.process, C.byref(code))
    return code.value


sys.exit(main())
