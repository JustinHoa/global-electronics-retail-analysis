import os
import pandas as pd
from sqlalchemy import create_engine, text
from dotenv import load_dotenv

# Load các biến từ file .env vào môi trường
load_dotenv()

# --- 1. CẤU HÌNH KẾT NỐI QUA BIẾN MÔI TRƯỜNG ---
DB_USER = os.getenv("DB_USER")
DB_PASSWORD = os.getenv("DB_PASSWORD")
DB_HOST = os.getenv("DB_HOST", "localhost")
DB_PORT = os.getenv("DB_PORT", "5432")
DB_NAME = os.getenv("DB_NAME")

# Tạo connection string an toàn
connection_string = f"postgresql://{DB_USER}:{DB_PASSWORD}@{DB_HOST}:{DB_PORT}/{DB_NAME}"
engine = create_engine(connection_string)

# Đường dẫn thư mục chứa dữ liệu CSV
DATA_DIR = "./data"

def clean_column_names(df):
    """Chuẩn hóa tên cột: viết thường, thay khoảng trắng và ký tự đặc biệt bằng dấu _"""
    df.columns = (
        df.columns.str.strip()
        .str.lower()
        .str.replace(" ", "_")
        .str.replace("-", "_")
        .str.replace(".", "")
    )
    return df

def import_csv_to_postgres():
    # Kiểm tra kết nối database
    try:
        with engine.connect() as conn:
            conn.execute(text("SELECT 1"))
        print(" kết nối PostgreSQL thành công!")
    except Exception as e:
        print(f" Lỗi kết nối PostgreSQL: {e}")
        return

    # Danh sách các file và tên bảng tương ứng trong PostgreSQL
    files_mapping = {
        "Customers.csv": "customers",
        "Products.csv": "products",
        "Stores.csv": "stores",
        "Exchange_Rates.csv": "exchange_rates",
        "Sales.csv": "sales"
    }

    for file_name, table_name in files_mapping.items():
        file_path = os.path.join(DATA_DIR, file_name)
        
        if not os.path.exists(file_path):
            print(f"⚠️ Không tìm thấy file {file_name} trong thư mục {DATA_DIR}. Bỏ qua.")
            continue
        
        print(f"Đang xử lý và import bảng: {table_name} từ {file_name}...")
        
        # Đọc dữ liệu từ CSV
        # Chỉ coi ô trống là NULL: mã bang "NA" (Napoli, Ý) là giá trị hợp lệ
        df = pd.read_csv(
            file_path, encoding="cp1252", low_memory=False,
            keep_default_na=False, na_values=[""],
        )
        
        # Chuẩn hóa tên cột
        df = clean_column_names(df)
        
        # Xử lý định dạng ngày tháng cụ thể cho từng bảng (tránh lỗi kiểu dữ liệu)
        if table_name == "customers" and "birthday" in df.columns:
            df["birthday"] = pd.to_datetime(df["birthday"], errors="coerce")
        elif table_name == "stores" and "open_date" in df.columns:
            df["open_date"] = pd.to_datetime(df["open_date"], errors="coerce")
        elif table_name == "exchange_rates" and "date" in df.columns:
            df["date"] = pd.to_datetime(df["date"], errors="coerce")
        elif table_name == "sales":
            if "order_date" in df.columns:
                df["order_date"] = pd.to_datetime(df["order_date"], errors="coerce")
            if "delivery_date" in df.columns:
                df["delivery_date"] = pd.to_datetime(df["delivery_date"], errors="coerce")

        # Ghi vào PostgreSQL (chunksize giúp tối ưu khi bảng Sales có dung lượng lớn)
        try:
            df.to_sql(
                name=table_name,
                con=engine,
                if_exists="replace",  # 'replace' tạo mới bảng, 'append' nếu muốn nối tiếp
                index=False,
                chunksize=10000 
            )
            print(f" Đã import thành công {len(df)} dòng vào bảng '{table_name}'.")
        except Exception as e:
            print(f" Lỗi khi import bảng {table_name}: {e}")

    print("\n Hoàn tất quá trình nạp dữ liệu toàn bộ Database!")

if __name__ == "__main__":
    import_csv_to_postgres()