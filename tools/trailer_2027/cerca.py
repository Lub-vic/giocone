import sys,glob
from concurrent.futures import ProcessPoolExecutor
from lampi import f
if __name__=="__main__":
    with ProcessPoolExecutor(5) as e:
        for r in e.map(f,sys.argv[1:]): print(*r)
