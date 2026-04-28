using System;
using System.Data;
using System.Windows.Forms;
using Oracle.ManagedDataAccess.Client;

namespace ConnectOracle
{
    public partial class Form_Main : Form
    {
        public Form_Main()
        {
            InitializeComponent();
        }

        private void Form_Main_Load(object sender, EventArgs e)
        {
            LoadAllTablesToComboBox();
        }

        // Lấy toàn bộ tên bảng của User hiện tại đổ vào ComboBox
        private void LoadAllTablesToComboBox()
        {
            try
            {
                OracleConnection conn = Database.Get_Connect();
                if (conn.State != ConnectionState.Open) conn.Open();

                string sql = "SELECT table_name FROM user_tables ORDER BY table_name";
                OracleDataAdapter da = new OracleDataAdapter(sql, conn);
                DataTable dt = new DataTable();
                da.Fill(dt);

                // Gán dữ liệu cho ComboBox
                cboTables.DisplayMember = "TABLE_NAME";
                cboTables.ValueMember = "TABLE_NAME";
                cboTables.DataSource = dt;

                // Mặc định không chọn bảng nào để tránh lỗi load dữ liệu khi chưa sẵn sàng
                cboTables.SelectedIndex = -1;
            }
            catch (Exception ex)
            {
                MessageBox.Show("Lỗi nạp danh sách bảng: " + ex.Message);
            }
        }

        private void cboTables_SelectedIndexChanged(object sender, EventArgs e)
        {
            // Kiểm tra tránh trường hợp SelectedValue là System.Data.DataRowView
            if (cboTables.SelectedIndex != -1 && cboTables.SelectedValue != null)
            {
                // Lấy tên bảng chuẩn từ GetItemText
                string tableName = cboTables.GetItemText(cboTables.SelectedItem);

                if (tableName != "System.Data.DataRowView")
                {
                    LoadDataToGrid(tableName);
                }
            }
        }

        private void LoadDataToGrid(string tableName)
        {
            try
            {
                OracleConnection conn = Database.Get_Connect();
                // Truy vấn lấy dữ liệu đã INSERT trong bảng đó
                string query = "SELECT * FROM " + tableName;

                OracleDataAdapter da = new OracleDataAdapter(query, conn);
                DataTable dt = new DataTable();
                da.Fill(dt);

                // Hiển thị lên lưới
                dgvData.DataSource = dt;

                // Tự động chỉnh độ rộng cột cho đẹp
                dgvData.AutoSizeColumnsMode = DataGridViewAutoSizeColumnsMode.DisplayedCells;
            }
            catch (Exception ex)
            {
                MessageBox.Show("Lỗi truy xuất bảng " + tableName + ": " + ex.Message);
            }
        }

        // Xử lý lỗi hiển thị (đặc biệt là các cột chứa dữ liệu lạ hoặc hình ảnh lỗi)
        private void dgvData_DataError(object sender, DataGridViewDataErrorEventArgs e)
        {
            e.ThrowException = false; // Ngăn chặn hộp thoại lỗi hệ thống hiện lên
        }
    }
}