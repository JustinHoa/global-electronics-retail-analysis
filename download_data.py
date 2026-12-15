import kagglehub
import os
import shutil
import pandas as pd

# 1. Download dataset from Kaggle
source_path = kagglehub.dataset_download(
    "bhavikjikadara/global-electronics-retailers"
)

# 2. Create local data directory
data_path = "data"
os.makedirs(data_path, exist_ok=True)

# 3. Copy all downloaded files to local directory
for file in os.listdir(source_path):
    source_file = os.path.join(source_path, file)
    destination_file = os.path.join(data_path, file)

    if os.path.isfile(source_file):
        shutil.copy2(source_file, destination_file)

print("Dataset saved to:", os.path.abspath(data_path))

# 4. List local files
print("\nFiles in .data/:")
for file in os.listdir(data_path):
    print(file)

# 5. Load CSV files into DataFrames
data = {}

for file in os.listdir(data_path):
    if file.lower().endswith(".csv"):
        table_name = os.path.splitext(file)[0]

        file_path = os.path.join(data_path, file)

        data[table_name] = pd.read_csv(
            file_path,
            encoding="cp1252",
        )

        print(f"{table_name}: {data[table_name].shape}")