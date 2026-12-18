@echo off
rem 双击这个文件 = 启动 Jupyter Notebook，打开的是整个项目文件夹（会自动打开浏览器）
cd /d "%~dp0"
"C:\Users\tanchang\kronos_tw_validation\venv\Scripts\python.exe" -m notebook
