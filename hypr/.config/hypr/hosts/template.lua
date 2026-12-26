-- Copy to <hostname>.lua and re-run setup.sh

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
-- hl.monitor({ output = "DP-1", mode = "2560x1440@144", position = "1920x0", scale = 1 })

-- NVIDIA
-- hl.env("LIBVA_DRIVER_NAME", "nvidia")
-- hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
-- hl.env("NVD_BACKEND", "direct")

-- hl.config({ input = { touchpad = { natural_scroll = true } } })
