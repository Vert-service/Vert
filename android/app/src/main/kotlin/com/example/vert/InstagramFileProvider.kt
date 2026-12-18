package com.example.vert

import androidx.core.content.FileProvider

/** 다른 플러그인의 FileProvider 와 겹치지 않도록 분리 */
class InstagramFileProvider : FileProvider()
