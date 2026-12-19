curl -fsSL https://raw.githubusercontent.com/dkpankaj1/u24_10_fix/main/install.sh | sudo bash
### or
# Download repository ZIP
curl -fL https://github.com/dkpankaj1/u24_10_fix/archive/refs/heads/main.zip -o u24_10_fix.zip

# Install unzip if required
sudo apt install unzip -y

# Extract
unzip u24_10_fix.zip

# Enter directory
cd u24_10_fix-main

# Make executable
chmod +x install.sh

# Execute
sudo ./install.sh
