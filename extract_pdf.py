import re

def extract_strings(filename, min_len=4):
    with open(filename, 'rb') as f:
        content = f.read()
    
    # Simple regex to find readable strings
    # We look for sequences of printable characters
    strings = re.findall(b'[a-zA-Z0-9_().,:; -]{' + str(min_len).encode() + b',}', content)
    
    # Filter for keywords like P17, PIN, IO
    relevant = []
    for s in strings:
        try:
            decoded = s.decode('utf-8', errors='ignore')
            if any(k in decoded for k in ['P17', 'P15', 'LED', 'SW', 'CLK', 'UART', 'RX', 'TX', 'Button']):
                relevant.append(decoded)
        except:
            pass
            
    print(f"Found {len(relevant)} relevant strings:")
    for r in relevant[:100]:
        print(r)

if __name__ == "__main__":
    extract_strings("Ego1_UserManual_v2.2(1).pdf")
